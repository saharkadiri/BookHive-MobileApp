import '../../../core/database/db_helper.dart';
import '../../../core/models/listing_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/services/api_client.dart';

/// Repository managing marketplace sale & exchange listings.
class StoreRepository {
  final DbHelper _db;
  final ApiClient _api;

  StoreRepository(this._db, this._api);

  Future<List<StoreListingModel>> fetchListings() async {
    await _db.init();
    try {
      final res = await _api.getJson('/api/listings');
      final remote = (res['listings'] as List<dynamic>)
          .map((e) => StoreListingModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (remote.isNotEmpty) {
        _db.listings
          ..clear()
          ..addAll(remote);
        await _db.persistAll();
      }
    } catch (_) {}
    return List.unmodifiable(_db.listings);
  }

  Future<ReturnResult<StoreListingModel>> addListing(
    StoreListingModel listing,
  ) async {
    _db.listings.insert(0, listing);
    await _db.persistAll();
    try {
      final res = await _api.postJson('/api/listings', listing.toJson());
      final created =
          StoreListingModel.fromJson(res['listing'] as Map<String, dynamic>);
      final idx = _db.listings.indexWhere((l) => l.id == listing.id);
      if (idx != -1) {
        _db.listings[idx] = created;
        await _db.persistAll();
      }
      return ReturnResult.ok(
        message: listing.isForExchange
            ? 'Exchange listing published!'
            : '"${listing.title}" is now listed for sale!',
        data: created,
      );
    } catch (_) {
      await _db.enqueueMutation(
        type: 'listing_create',
        payload: listing.toJson(),
      );
      return ReturnResult.ok(
        message: listing.isForExchange
            ? 'Exchange listing saved locally!'
            : '"${listing.title}" saved locally for sale!',
        data: listing,
      );
    }
  }

  Future<ReturnResult<StoreListingModel>> updateListing(
    StoreListingModel listing,
  ) async {
    final idx = _db.listings.indexWhere((l) => l.id == listing.id);
    if (idx != -1) {
      _db.listings[idx] = listing;
      await _db.persistAll();
    }
    try {
      await _api.putJson('/api/listings/${listing.id}', listing.toJson());
    } catch (_) {}
    return ReturnResult.ok(
      message: 'Listing changes saved!',
      data: listing,
    );
  }

  Future<ReturnResult<void>> removeListing(String listingId) async {
    _db.listings.removeWhere((l) => l.id == listingId);
    await _db.persistAll();
    try {
      await _api.deleteJson('/api/listings/$listingId');
    } catch (_) {}
    return const ReturnResult.ok(message: 'Listing removed.');
  }
}
