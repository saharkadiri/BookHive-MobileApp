import '../database/db_helper.dart';
import '../models/return_result.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SyncService {
  final DbHelper _db;
  final SupabaseClient _supabase;
  DateTime? _lastSyncedAt;
  bool _lastSyncOnline = false;

  SyncService(this._db, this._supabase);

  DateTime? get lastSyncedAt => _lastSyncedAt;
  bool get isBackendReachable => _lastSyncOnline;

  Future<ReturnResult<DateTime>> syncNow() async {
    try {
      if (_supabase.auth.currentUser == null) {
        await _supabase.from('books').select('id').limit(1);
        _lastSyncOnline = true;
        if (_db.pendingMutations.isNotEmpty) {
          return const ReturnResult.error(
            'Sign in to sync the changes saved on this device.',
          );
        }
      } else {
        for (final mutation
            in List<Map<String, dynamic>>.from(_db.pendingMutations)) {
          await _applyMutation(mutation);
          await _db.removePendingMutation(mutation['localId'] as int);
        }
        await _supabase.from('books').select('id').limit(1);
        _lastSyncOnline = true;
      }
      _lastSyncedAt = DateTime.now();
      return ReturnResult.ok(
        message: 'Synced with Supabase.',
        data: _lastSyncedAt,
      );
    } on Exception catch (error) {
      _lastSyncOnline = false;
      return ReturnResult.error('Supabase sync failed: $error');
    }
  }

  Future<void> _applyMutation(Map<String, dynamic> mutation) async {
    final payload = Map<String, dynamic>.from(
      mutation['payload'] as Map? ?? const {},
    );
    final type = mutation['type'] as String?;
    switch (type) {
      case 'library_entry_upsert':
        await _supabase
            .from('library_entries')
            .upsert(payload, onConflict: 'user_id,book_id');
      case 'library_entry_delete':
        await _supabase
            .from('library_entries')
            .delete()
            .eq('user_id', payload['user_id'])
            .eq('book_id', payload['book_id']);
      case 'library_status':
        final bookId = mutation['bookId'] as String?;
        if (bookId == null) {
          throw StateError('Queued library change has no book.');
        }
        payload['book_id'] = bookId;
        payload['user_id'] ??= _supabase.auth.currentUser!.id;
        payload['status'] =
            _databaseReadingStatus(payload['status'] as String?);
        await _supabase
            .from('library_entries')
            .upsert(payload, onConflict: 'user_id,book_id');
      case 'reading_note_insert':
        final localNoteId = payload.remove('local_note_id');
        final row = await _supabase
            .from('reading_notes')
            .insert(payload)
            .select()
            .single();
        if (localNoteId is String) {
          await _db.replaceLocalNoteId(
            localNoteId,
            Map<String, dynamic>.from(row),
          );
        }
      case 'reading_note_update':
        final id = payload.remove('id');
        await _supabase.from('reading_notes').update(payload).eq('id', id);
      case 'reading_note_delete':
        await _supabase.from('reading_notes').delete().eq('id', payload['id']);
      case 'listing_insert':
        final localId = payload.remove('local_listing_id');
        final row = await _supabase
            .from('marketplace_listings')
            .insert(payload)
            .select('id')
            .single();
        if (localId is String) {
          await _db.replaceLocalListingId(localId, row['id'] as String);
        }
      case 'listing_update':
        final id = payload.remove('id');
        await _supabase
            .from('marketplace_listings')
            .update(payload)
            .eq('id', id);
      case 'listing_delete':
        await _supabase
            .from('marketplace_listings')
            .delete()
            .eq('id', payload['id']);
      case 'book_review_upsert':
        await _supabase
            .from('book_reviews')
            .upsert(payload, onConflict: 'book_id,author_id');
      default:
        throw StateError('Unsupported queued change: $type');
    }
  }

  String _databaseReadingStatus(String? status) {
    return switch (status) {
      'reading' => 'currently_reading',
      'finished' => 'completed',
      'wantToRead' => 'want_to_read',
      'currently_reading' ||
      'completed' ||
      'want_to_read' ||
      'abandoned' =>
        status!,
      _ => throw StateError('Unsupported reading status: $status'),
    };
  }
}
