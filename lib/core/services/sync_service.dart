import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../database/db_helper.dart';
import '../models/return_result.dart';
import '../utils/network_errors.dart';

/// Replays the changes a reader made while offline.
class SyncService {
  final DbHelper _db;
  final SupabaseClient _supabase;
  DateTime? _lastSyncedAt;
  bool _lastSyncOnline = false;
  Future<ReturnResult<DateTime>>? _running;

  SyncService(this._db, this._supabase);

  DateTime? get lastSyncedAt => _lastSyncedAt;
  bool get hasPendingChanges => _db.pendingMutations.isNotEmpty;
  bool get isBackendReachable => _lastSyncOnline;

  /// Two syncs at once would send the same change twice, so callers share one.
  Future<ReturnResult<DateTime>> syncNow() =>
      _running ??= _sync().whenComplete(() => _running = null);

  Future<ReturnResult<DateTime>> _sync() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      return const ReturnResult.error(
        'Sign in to sync the changes saved on this device.',
      );
    }

    for (final mutation
        in List<Map<String, dynamic>>.from(_db.pendingMutations)) {
      final payload = Map<String, dynamic>.from(
        mutation['payload'] as Map? ?? const {},
      );
      final owner = payload.remove(DbHelper.ownerKey) ?? payload['user_id'];
      if (owner != null && owner != userId) continue;
      try {
        await _applyMutation(mutation['type'] as String?, payload);
      } catch (error) {
        if (isOfflineError(error)) {
          _lastSyncOnline = false;
          return ReturnResult.error(errorMessage(error));
        }
        // The server refused it, for example because the book is gone. Keeping
        // it would block every later change.
        debugPrint('Dropped a change the server refused: $error');
      }
      await _db.removePendingMutation(mutation['localId'] as int);
    }

    _lastSyncOnline = true;
    _lastSyncedAt = DateTime.now();
    return ReturnResult.ok(message: 'Synced.', data: _lastSyncedAt);
  }

  Future<void> _applyMutation(
    String? type,
    Map<String, dynamic> payload,
  ) async {
    switch (type) {
      case 'library_entry_upsert':
        await _supabase
            .from('library_entries')
            .upsert(payload, onConflict: 'user_id,book_id');
      case 'library_entry_delete':
        await _supabase
            .from('library_entries')
            .delete()
            .eq('user_id', payload['user_id'] as Object)
            .eq('book_id', payload['book_id'] as Object);
      case 'reading_note_insert':
        final localNoteId = payload.remove('local_note_id');
        final row = await _supabase
            .from('reading_notes')
            .insert(payload)
            .select()
            .single();
        if (localNoteId is String) {
          await _db.replaceLocalNoteId(localNoteId, row);
        }
      case 'reading_note_update':
        final id = payload.remove('id') as Object;
        await _supabase.from('reading_notes').update(payload).eq('id', id);
      case 'reading_note_delete':
        await _supabase
            .from('reading_notes')
            .delete()
            .eq('id', payload['id'] as Object);
      case 'book_review_upsert':
        await _supabase
            .from('book_reviews')
            .upsert(payload, onConflict: 'book_id,author_id');
      default:
        throw StateError('Unsupported queued change: $type');
    }
  }
}
