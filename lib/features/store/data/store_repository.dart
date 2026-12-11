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
      final rows = await _supabase
          .from('marketplace_listings')
          .select()
          .order('created_at', ascending: false);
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
      final booksById = {
        for (final book in books) book['id'] as String: book,
      };
      final profilesById = {
        for (final profile in profiles) profile['id'] as String: profile,
      };
      final listings = <StoreListingModel>[];
      for (final row in rows) {
        final book = booksById[row['book_id']];
        final profile = profilesById[row['seller_id']];
        if (book == null || profile == null) continue;
        listings.add(_listingFromRows(row, book, profile));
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
    final payload = _listingPayload(listing, userId);
    try {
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
      _db.listings.insert(0, created);
      await _db.persistAll();
      return ReturnResult.ok(
        message: listing.isForExchange
            ? 'Exchange listing published!'
            : '"${listing.title}" is now listed for sale!',
        data: created,
      );
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      if (error is AuthException) return ReturnResult.error(error.message);
      if (error is! ClientException && error is! TimeoutException) rethrow;
      _db.listings.insert(0, listing);
      await _db.enqueueMutation(
        type: 'listing_insert',
        payload: {...payload, 'local_listing_id': listing.id},
      );
      await _db.persistAll();
      return ReturnResult.ok(
        message: 'Listing saved on this device. Sync will retry: $error',
        data: listing,
      );
    }
  }

  Future<ReturnResult<StoreListingModel>> updateListing(
    StoreListingModel listing,
  ) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error('Sign in to edit your listing.');
    }
    final payload = _listingPayload(listing, userId)
      ..remove('seller_id')
      ..['id'] = listing.id;
    try {
      await _supabase.from('marketplace_listings').update({
        'description': payload['description'],
        'condition': payload['condition'],
        'book_format': payload['book_format'],
        'language': payload['language'],
        'listing_type': payload['listing_type'],
        'price_da': payload['price_da'],
        'exchange_note': payload['exchange_note'],
        'status': payload['status'],
      }).eq('id', listing.id);
      await _saveListing(listing);
      return ReturnResult.ok(message: 'Listing changes saved!', data: listing);
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      if (error is AuthException) return ReturnResult.error(error.message);
      if (error is! ClientException && error is! TimeoutException) rethrow;
      await _db.enqueueMutation(type: 'listing_update', payload: payload);
      await _saveListing(listing);
      return ReturnResult.ok(
        message:
            'Listing changes saved on this device. Sync will retry: $error',
        data: listing,
      );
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
          .eq('seller_id', userId);
      _db.listings.removeWhere((listing) => listing.id == listingId);
      await _db.persistAll();
      return const ReturnResult.ok(message: 'Listing removed.');
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      if (error is AuthException) return ReturnResult.error(error.message);
      if (error is! ClientException && error is! TimeoutException) rethrow;
      await _db.enqueueMutation(
        type: 'listing_delete',
        payload: {'id': listingId, 'seller_id': userId},
      );
      _db.listings.removeWhere((listing) => listing.id == listingId);
      await _db.persistAll();
      return ReturnResult.ok(
        message:
            'Listing removal saved on this device. Sync will retry: $error',
      );
    }
  }

  Map<String, dynamic> _listingPayload(
    StoreListingModel listing,
    String sellerId,
  ) {
    return {
      'book_id': listing.bookId,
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
    if (book == null || profile == null) return null;
    return _listingFromRows(row, book, profile);
  }

  StoreListingModel _listingFromRows(
    Map<String, dynamic> row,
    Map<String, dynamic> book,
    Map<String, dynamic> seller,
  ) {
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
      sellerPhone: '',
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
