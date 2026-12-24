import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/database/db_helper.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/listing_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/services/media_service.dart';
import '../../../core/utils/network_errors.dart';

class StoreRepository {
  final DbHelper _db;
  final SupabaseClient _supabase;
  final MediaService _media;

  StoreRepository(this._db, this._supabase, this._media);

  Future<List<StoreListingModel>> fetchListings() async {
    await _db.init();
    try {
      final listings = await _load();
      _db.listings
        ..clear()
        ..addAll(listings);
      await _db.persistAll();
      return List.unmodifiable(listings);
    } catch (error) {
      if (isOfflineError(error) && _db.listings.isNotEmpty) {
        return List.unmodifiable(_db.listings);
      }
      rethrow;
    }
  }

  Future<List<StoreListingModel>> _load({String? onlyId}) async {
    var query = _supabase.from('marketplace_listings').select();
    if (onlyId != null) query = query.eq('id', onlyId);
    final rows = await query.order('created_at', ascending: false);
    if (rows.isEmpty) return const [];

    final [books, sellers, contacts, packages, saved] = await Future.wait([
      _supabase
          .from('books')
          .select()
          .inFilter('id', {for (final row in rows) row['book_id']}.toList()),
      _supabase
          .from('public_profiles')
          .select()
          .inFilter('id', {for (final row in rows) row['seller_id']}.toList()),
      _supabase.from('marketplace_seller_contacts').select('listing_id, phone'),
      _supabase.from('seller_packages').select(),
      _supabase.from('saved_listings').select('listing_id'),
    ]);

    final booksById = {for (final row in books) row['id']: row};
    final sellersById = {for (final row in sellers) row['id']: row};
    final packagesById = {for (final row in packages) row['user_id']: row};
    final phones = {
      for (final row in contacts) row['listing_id']: row['phone'] as String,
    };
    final savedIds = {for (final row in saved) row['listing_id']};

    final listings = <StoreListingModel>[];
    for (final row in rows) {
      final bookRow = booksById[row['book_id']];
      if (bookRow == null) continue;
      final book = BookModel.fromRow(bookRow);
      final seller = sellersById[row['seller_id']] ?? const {};
      final package = packagesById[row['seller_id']] ?? const {};
      listings.add(
        StoreListingModel(
          id: row['id'] as String,
          bookId: book.id,
          title: book.title,
          author: book.author,
          description: row['description'] as String? ?? '',
          genre: book.genre,
          condition: row['condition'] as String? ?? '',
          format: row['book_format'] as String? ?? '',
          language: row['language'] as String? ?? '',
          type: row['listing_type'] == 'exchange'
              ? ListingType.exchange
              : ListingType.sale,
          status: switch (row['status']) {
            'sold' => ListingStatus.sold,
            'reserved' || 'withdrawn' => ListingStatus.reserved,
            _ => ListingStatus.available,
          },
          priceDa: (row['price_da'] as num?)?.toInt(),
          exchangeNote: row['exchange_note'] as String?,
          photoUrl: row['photo_url'] as String?,
          coverUrl: book.coverUrl,
          sellerId: row['seller_id'] as String,
          sellerName: seller['full_name'] as String? ?? '',
          sellerUsername: seller['username'] as String? ?? '',
          sellerCity: seller['city'] as String? ?? '',
          sellerPhone: phones[row['id']] ?? '',
          sellerRating: (seller['seller_rating'] as num?)?.toDouble() ?? 0,
          sellerReviewCount:
              (seller['seller_review_count'] as num?)?.toInt() ?? 0,
          sellerAvatarUrl: seller['avatar_url'] as String?,
          isSaved: savedIds.contains(row['id']),
          isBoosted: package['is_boosted'] as bool? ?? false,
          isSponsored: package['is_advertiser'] as bool? ?? false,
          coverStartColor: book.coverStartColor,
          coverEndColor: book.coverEndColor,
          coverTextColor: book.coverTextColor,
        ),
      );
    }
    return listings;
  }

  /// Publishes [listing], whose `bookId` must be a book of the catalogue.
  Future<ReturnResult<StoreListingModel>> addListing(
    StoreListingModel listing, {
    PickedPhoto? photo,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return ReturnResult.error('Sign in to publish a listing.');
    }
    String? photoUrl;
    try {
      final phone = listing.sellerPhone.trim();
      if (phone.isNotEmpty) {
        await _supabase
            .from('profiles')
            .update({'phone': phone}).eq('id', userId);
      }
      if (photo != null) {
        photoUrl = await _media.upload(
          bucket: MediaService.listingPhotos,
          userId: userId,
          photo: photo,
        );
      }
      final row = await _supabase
          .from('marketplace_listings')
          .insert({
            ..._editableColumns(listing),
            'book_id': listing.bookId,
            'seller_id': userId,
            'listing_type': listing.type.name,
            'photo_url': photoUrl,
          })
          .select('id')
          .single();
      return ReturnResult.ok(
        message: listing.isForExchange
            ? 'Exchange listing published!'
            : '"${listing.title}" is now listed for sale!',
        data: await _refresh(row['id'] as String),
      );
    } on Exception catch (error) {
      await _media.remove(bucket: MediaService.listingPhotos, url: photoUrl);
      return ReturnResult.error(_listingError(error, listing));
    }
  }

  Future<ReturnResult<StoreListingModel>> updateListing(
    StoreListingModel listing, {
    PickedPhoto? photo,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return ReturnResult.error('Sign in to edit your listing.');
    }
    String? newPhotoUrl;
    try {
      if (photo != null) {
        newPhotoUrl = await _media.upload(
          bucket: MediaService.listingPhotos,
          userId: userId,
          photo: photo,
        );
      }
      await _supabase
          .from('marketplace_listings')
          .update({
            ..._editableColumns(listing),
            if (newPhotoUrl != null) 'photo_url': newPhotoUrl,
          })
          .eq('id', listing.id)
          .eq('seller_id', userId)
          .select('id')
          .single();
      if (newPhotoUrl != null) {
        await _media.remove(
          bucket: MediaService.listingPhotos,
          url: listing.photoUrl,
        );
      }
      return ReturnResult.ok(
        message: 'Listing changes saved!',
        data: await _refresh(listing.id),
      );
    } on Exception catch (error) {
      await _media.remove(
        bucket: MediaService.listingPhotos,
        url: newPhotoUrl,
      );
      return ReturnResult.error(_listingError(error, listing));
    }
  }

  Future<ReturnResult<void>> removeListing(StoreListingModel listing) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return ReturnResult.error('Sign in to remove your listing.');
    }
    try {
      await _supabase
          .from('marketplace_listings')
          .delete()
          .eq('id', listing.id)
          .eq('seller_id', userId)
          .select('id')
          .single();
      await _media.remove(
        bucket: MediaService.listingPhotos,
        url: listing.photoUrl,
      );
      _db.listings.removeWhere((item) => item.id == listing.id);
      await _db.persistAll();
      return ReturnResult.ok(message: 'Listing removed.');
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<StoreListingModel>> toggleSaved(
    StoreListingModel listing,
  ) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return ReturnResult.error('Sign in to save a listing.');
    }
    try {
      final saved = _supabase.from('saved_listings');
      if (listing.isSaved) {
        await saved.delete().eq('user_id', userId).eq('listing_id', listing.id);
      } else {
        await saved.insert({'user_id': userId, 'listing_id': listing.id});
      }
      return ReturnResult.ok(
        message: listing.isSaved ? 'Listing unsaved.' : 'Listing saved.',
        data: listing.copyWith(isSaved: !listing.isSaved),
      );
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  /// A reader can have one active listing of each type per book.
  String _listingError(Exception error, StoreListingModel listing) {
    if (error is PostgrestException && error.code == '23505') {
      return listing.isForExchange
          ? 'You already have this book listed for exchange.'
          : 'You already have this book listed for sale.';
    }
    return errorMessage(error);
  }

  Map<String, dynamic> _editableColumns(StoreListingModel listing) => {
        'description': listing.description.trim(),
        'condition': listing.condition,
        'book_format': listing.format,
        'language': listing.language,
        'price_da': listing.isForSale ? listing.priceDa : null,
        'exchange_note':
            listing.isForExchange ? listing.exchangeNote?.trim() : null,
        'status': switch (listing.status) {
          ListingStatus.available => 'active',
          ListingStatus.reserved => 'reserved',
          ListingStatus.sold => 'sold',
        },
      };

  Future<StoreListingModel> _refresh(String id) async {
    final loaded = await _load(onlyId: id);
    if (loaded.isEmpty) throw StateError('Listing not found.');
    final index = _db.listings.indexWhere((item) => item.id == id);
    if (index == -1) {
      _db.listings.insert(0, loaded.first);
    } else {
      _db.listings[index] = loaded.first;
    }
    await _db.persistAll();
    return loaded.first;
  }
}
