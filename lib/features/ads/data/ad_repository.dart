import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/models/ad_model.dart';
import '../../../core/models/book_model.dart';
import '../../../core/models/return_result.dart';
import '../../../core/services/media_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/network_errors.dart';

class AdRepository {
  final SupabaseClient _supabase;
  final MediaService _media;

  AdRepository(this._supabase, this._media);

  Future<List<AdModel>?> fetchAds() async {
    if (_supabase.auth.currentUser == null) return null;
    final rows = await _supabase.rpc<dynamic>('get_ads');
    return rows is List ? _adsFrom(rows) : null;
  }

  Future<List<AdModel>> fetchMyAds() async {
    if (_supabase.auth.currentUser == null) return const [];
    final rows = await _supabase.rpc<dynamic>('my_ads');
    return rows is List ? _adsFrom(rows) : const [];
  }

  Future<ReturnResult<void>> save({
    AdModel? previous,
    required String title,
    required String body,
    required AdTarget opens,
    String? listingId,
    String? imagePath,
    PickedPhoto? photo,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return ReturnResult.error('Sign in to create an ad.');
    String? uploaded;
    try {
      if (photo != null) {
        uploaded = await _media.upload(
          bucket: MediaService.listingPhotos,
          userId: userId,
          photo: photo,
        );
      }
      final values = {
        'title': title.trim(),
        'body': body.trim(),
        'opens': opens.name,
        'listing_id': opens == AdTarget.listing ? listingId : null,
        'image_path': uploaded == null
            ? imagePath
            : '$userId/${Uri.parse(uploaded).pathSegments.last}',
      };
      if (previous == null) {
        await _supabase.from('ads').insert(values);
      } else {
        await _supabase.from('ads').update(values).eq('id', previous.id);
        if (values['image_path'] != previous.imagePath) {
          await _removePhoto(previous);
        }
      }
      return ReturnResult.ok();
    } on Exception catch (error) {
      await _media.remove(bucket: MediaService.listingPhotos, url: uploaded);
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<void>> setPaused(AdModel ad, {required bool isPaused}) =>
      _run(() => _supabase
          .from('ads')
          .update({'is_paused': isPaused}).eq('id', ad.id));

  Future<ReturnResult<void>> delete(AdModel ad) => _run(() async {
        await _supabase.from('ads').delete().eq('id', ad.id);
        await _removePhoto(ad);
      });

  Future<ReturnResult<void>> report(AdModel ad, String reason) =>
      _run(() async {
        try {
          await _supabase
              .from('ad_reports')
              .insert({'ad_id': ad.id, 'reason': reason});
        } on PostgrestException catch (error) {
          if (error.code != '23505') rethrow;
        }
      });

  Future<void> _removePhoto(AdModel ad) async {
    if (ad.imagePath == null) return;
    await _media.remove(bucket: MediaService.listingPhotos, url: ad.imageUrl);
  }

  Future<ReturnResult<void>> _run(Future<void> Function() action) async {
    try {
      await action();
      return ReturnResult.ok();
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  List<AdModel> _adsFrom(List<dynamic> rows) => [
        for (final row in rows) _adFromRow(row as Map<String, dynamic>),
      ];

  AdModel _adFromRow(Map<String, dynamic> row) {
    final path = row['image_path'] as String?;
    return AdModel(
      id: row['id'] as String,
      ownerId: row['owner_id'] as String,
      title: row['title'] as String,
      body: row['body'] as String,
      opens: AdTarget.values.byName(row['opens'] as String),
      listingId: row['listing_id'] as String?,
      imagePath: path,
      imageUrl: path == null
          ? null
          : _supabase.storage
              .from(MediaService.listingPhotos)
              .getPublicUrl(path),
      book: row['book_title'] == null
          ? null
          : BookModel.fromRow({
              ...row,
              'title': row['book_title'],
              'author': row['book_author'] ?? '',
              'cover_url': row['photo_url'] ?? row['cover_url'],
            }),
      until: parseDate(row['until']),
      status: AdStatus.values.asNameMap()[row['status']] ?? AdStatus.live,
      isPaused: row['is_paused'] as bool? ?? false,
    );
  }
}
