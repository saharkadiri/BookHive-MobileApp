import 'dart:async';
import 'package:http/http.dart' show ClientException;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/database/db_helper.dart';
import '../../../core/models/listing_model.dart';
import '../../../core/models/return_result.dart';

class StoreRepository {
  final DbHelper _db;
  final SupabaseClient _supabase;

  StoreRepository(this._db, this._supabase);

  Future<List<StoreListingModel>> fetchListings() async {
    await _db.init();
    try {
      final fetchedRows = await _supabase
          .from('marketplace_listings')
          .select()
          .order('created_at', ascending: false);
      final rowsById = <String, Map<String, dynamic>>{};
      for (final row in fetchedRows) {
        rowsById.putIfAbsent(
          row['id'] as String,
          () => Map<String, dynamic>.from(row),
        );
      }
      final rows = rowsById.values.toList();
      if (rows.isEmpty) {
        _db.listings.clear();
        await _db.persistAll();
        return const [];
      }
      final bookIds =
          rows.map((row) => row['book_id'] as String).toSet().toList();
      final sellerIds =
          rows.map((row) => row['seller_id'] as String).toSet().toList();
      final books =
          await _supabase.from('books').select().inFilter('id', bookIds);
      final profiles = await _supabase
          .from('public_profiles')
          .select('id, username, full_name, city')
          .inFilter('id', sellerIds);
      // Contact details are private and may not be readable to every browser.
      // A missing contact must never hide the public listing itself.
      List<Map<String, dynamic>> contacts = [];
      try {
        contacts = await _supabase
            .from('marketplace_seller_contacts')
            .select('listing_id, phone')
            .inFilter('listing_id', rows.map((row) => row['id']).toList());
      } on PostgrestException {
        // The public listing remains useful without a phone number.
      }
      final booksById = {
        for (final book in books) book['id'] as String: book,
      };
      final profilesById = {
        for (final profile in profiles) profile['id'] as String: profile,
      };
      final phonesByListingId = {
        for (final contact in contacts)
          contact['listing_id'] as String: contact['phone'] as String,
      };
      final listings = <StoreListingModel>[];
      for (final row in rows) {
        final book = booksById[row['book_id']];
        final profile = profilesById[row['seller_id']];
        // Keep the listing visible if a seller's public profile is temporarily
        // unavailable (for example, because its row is hidden by an RLS policy).
        if (book == null) continue;
        listings.add(
          _listingFromRows(
            row,
            book,
            profile ?? <String, dynamic>{'id': row['seller_id']},
            sellerPhone: phonesByListingId[row['id']] ?? '',
          ),
        );
      }
      _db.listings
        ..clear()
        ..addAll(listings);
      await _db.persistAll();
      return List.unmodifiable(listings);
    } on Exception catch (error) {
      if (error is! ClientException && error is! TimeoutException) rethrow;
      if (_db.listings.isNotEmpty) return List.unmodifiable(_db.listings);
      rethrow;
    }
  }

  Future<ReturnResult<StoreListingModel>> addListing(
    StoreListingModel listing,
  ) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to publish a listing.');
    }
    try {
      if (listing.sellerPhone.trim().isNotEmpty) {
        await _supabase
            .from('profiles')
            .update({'phone': listing.sellerPhone.trim()})
            .eq('id', userId)
            .select('id')
            .single();
      }
      final bookId = await _resolveBookId(listing, userId);
      final payload = _listingPayload(listing, userId, bookId);
      final row = await _supabase
          .from('marketplace_listings')
          .insert(payload)
          .select()
          .single();
      final created = await _fetchListing(
        Map<String, dynamic>.from(row),
      );
      if (created == null) {
        return const ReturnResult.error(
          'Listing was created, but its book or seller profile could not be loaded.',
        );
      }
      _db.listings
        ..removeWhere((item) => item.id == created.id)
        ..insert(0, created);
      await _db.persistAll();
      return ReturnResult.ok(
        message: listing.isForExchange
            ? 'Exchange listing published!'
            : '"${listing.title}" is now listed for sale!',
        data: created,
      );
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on ClientException {
      return const ReturnResult.error(
        'Cannot reach Supabase right now. Check the emulator/device internet & DNS connection and try again.',
      );
    } on TimeoutException {
      return const ReturnResult.error(
        'Connection timed out while contacting Supabase. Please try again.',
      );
    } on Exception catch (error) {
      return ReturnResult.error(error.toString());
    }
  }

  Future<ReturnResult<StoreListingModel>> updateListing(
    StoreListingModel listing,
  ) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to edit your listing.');
    }
    try {
      final payload = _listingPayload(listing, userId, listing.bookId);
      await _supabase
          .from('marketplace_listings')
          .update({
            'description': payload['description'],
            'condition': payload['condition'],
            'book_format': payload['book_format'],
            'language': payload['language'],
            'listing_type': payload['listing_type'],
            'price_da': payload['price_da'],
            'exchange_note': payload['exchange_note'],
            'status': payload['status'],
          })
          .eq('id', listing.id)
          .eq('seller_id', userId)
          .select('id')
          .single();
      await _saveListing(listing);
      return ReturnResult.ok(message: 'Listing changes saved!', data: listing);
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on ClientException {
      return const ReturnResult.error(
        'Cannot reach Supabase right now. Check the emulator/device internet & DNS connection and try again.',
      );
    } on TimeoutException {
      return const ReturnResult.error(
        'Connection timed out while contacting Supabase. Please try again.',
      );
    } on Exception catch (error) {
      return ReturnResult.error(error.toString());
    }
  }

  Future<ReturnResult<void>> removeListing(String listingId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to remove your listing.');
    }
    try {
      await _supabase
          .from('marketplace_listings')
          .delete()
          .eq('id', listingId)
          .eq('seller_id', userId)
          .select('id')
          .single();
      _db.listings.removeWhere((listing) => listing.id == listingId);
      await _db.persistAll();
      return const ReturnResult.ok(message: 'Listing removed.');
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on ClientException {
      return const ReturnResult.error(
        'Cannot reach Supabase right now. Check the emulator/device internet & DNS connection and try again.',
      );
    } on TimeoutException {
      return const ReturnResult.error(
        'Connection timed out while contacting Supabase. Please try again.',
      );
    } on Exception catch (error) {
      return ReturnResult.error(error.toString());
    }
  }

  Future<String> _resolveBookId(
    StoreListingModel listing,
    String sellerId,
  ) async {
    if (listing.bookId != 'custom' && listing.bookId.isNotEmpty) {
      final existing = await _supabase
          .from('books')
          .select('id')
          .eq('id', listing.bookId)
          .maybeSingle();
      if (existing == null) {
        throw StateError('The selected book is no longer available.');
      }
      return existing['id'] as String;
    }

    final inserted = await _supabase
        .from('books')
        .insert({
          'title': listing.title.trim(),
          'author': listing.author.trim(),
          'description': '',
          'genre': listing.genre,
          'language': listing.language,
          'tags': <String>[],
          'submitted_by': sellerId,
          // A book created as part of a public store listing must be readable by
          // the store query immediately.
          'moderation_status': 'approved',
          'cover_start_color': _databaseColor(listing.coverStartColor),
          'cover_end_color': _databaseColor(listing.coverEndColor),
          'cover_text_color': _databaseColor(listing.coverTextColor),
        })
        .select('id')
        .single();
    return inserted['id'] as String;
  }

  Map<String, dynamic> _listingPayload(
    StoreListingModel listing,
    String sellerId,
    String bookId,
  ) {
    return {
      'book_id': bookId,
      'seller_id': sellerId,
      'description': listing.description.trim(),
      'condition': listing.condition,
      'book_format': listing.format,
      'language': listing.language,
      'listing_type': listing.type.name,
      'price_da': listing.priceDa,
      'exchange_note': listing.exchangeNote,
      'status': _databaseStatus(listing.status),
    };
  }

  Future<StoreListingModel?> _fetchListing(Map<String, dynamic> row) async {
    final book = await _supabase
        .from('books')
        .select()
        .eq('id', row['book_id'])
        .maybeSingle();
    final profile = await _supabase
        .from('public_profiles')
        .select('id, username, full_name, city')
        .eq('id', row['seller_id'])
        .maybeSingle();
    if (book == null) return null;
    Map<String, dynamic>? contact;
    try {
      contact = await _supabase
          .from('marketplace_seller_contacts')
          .select('phone')
          .eq('listing_id', row['id'])
          .maybeSingle();
    } on PostgrestException {
      // Phone is optional; don't turn a published listing into a failure.
    }
    return _listingFromRows(
      row,
      book,
      profile ?? <String, dynamic>{'id': row['seller_id']},
      sellerPhone: contact?['phone'] as String? ?? '',
    );
  }

  StoreListingModel _listingFromRows(Map<String, dynamic> row,
      Map<String, dynamic> book, Map<String, dynamic> seller,
      {String sellerPhone = ''}) {
    return StoreListingModel(
      id: row['id'] as String,
      bookId: row['book_id'] as String,
      title: book['title'] as String,
      author: book['author'] as String,
      description: row['description'] as String? ?? '',
      genre: book['genre'] as String? ?? '',
      condition: row['condition'] as String? ?? '',
      format: row['book_format'] as String? ?? '',
      language: row['language'] as String? ?? '',
      type: row['listing_type'] == 'exchange'
          ? ListingType.exchange
          : ListingType.sale,
      status: switch (row['status']) {
        'sold' => ListingStatus.sold,
        'withdrawn' => ListingStatus.reserved,
        _ => ListingStatus.available,
      },
      priceDa: (row['price_da'] as num?)?.toInt(),
      exchangeNote: row['exchange_note'] as String?,
      sellerId: seller['id'] as String,
      sellerName: seller['full_name'] as String? ?? '',
      sellerUsername: seller['username'] as String? ?? '',
      sellerCity: seller['city'] as String? ?? '',
      sellerPhone: sellerPhone,
      coverStartColor: Color(
        ((book['cover_start_color'] as num?)?.toInt() ?? 0xFFD9958F) &
            0xFFFFFFFF,
      ),
      coverEndColor: Color(
        ((book['cover_end_color'] as num?)?.toInt() ?? 0xFFB56B65) & 0xFFFFFFFF,
      ),
      coverTextColor: Color(
        ((book['cover_text_color'] as num?)?.toInt() ?? 0xFFFFFFFF) &
            0xFFFFFFFF,
      ),
    );
  }

  String _databaseStatus(ListingStatus status) {
    return switch (status) {
      ListingStatus.available => 'active',
      ListingStatus.reserved => 'withdrawn',
      ListingStatus.sold => 'sold',
    };
  }

  int _databaseColor(Color color) {
    final value = color.toARGB32();
    return value > 0x7FFFFFFF ? value - 0x100000000 : value;
  }

  Future<void> _saveListing(StoreListingModel listing) async {
    final index = _db.listings.indexWhere((item) => item.id == listing.id);
    if (index == -1) {
      _db.listings.insert(0, listing);
    } else {
      _db.listings[index] = listing;
    }
    await _db.persistAll();
  }
}
