import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../models/book_model.dart';
import '../models/library_entry_model.dart';
import '../models/listing_model.dart';
import '../models/notification_model.dart';
import '../models/post_model.dart';
import '../models/user_model.dart';

/// Offline-first local database helper backed by SQLite (mobile) and
/// SharedPreferences JSON fallback (tests / desktop / web).
class DbHelper {
  DbHelper._internal();
  static final DbHelper instance = DbHelper._internal();
  static const _kSnapshotKey = 'bookhive_local_snapshot_v1';
  static const _kMutationsKey = 'bookhive_pending_mutations_v1';
  static const _legacyDemoBookIds = {
    'b_yellowface',
    'b_beesting',
    'b_honeyspice',
    'b_midnight',
    'b_gatsby',
    'b_starless',
    'b_atlas',
    'b_family',
    'b_circe',
    'b_nightingale',
    'b_normal',
    'b_educated',
    'b_hating',
    'b_littlewomen',
  };
  static const _legacyDemoUserIds = {
    'u_lina',
    'u_nina',
    'u_sarah',
    'u_nadia',
    'u_amine',
  };
  static const _legacyDemoListingIds = {
    'l_1',
    'l_2',
    'l_3',
    'l_4',
    'l_5',
    'l_6',
  };
  static const _legacyDemoPostIds = {'p_1', 'p_2', 'p_3', 'p_4', 'p_5'};
  static const _legacyDemoNotificationIds = {
    'notif_1',
    'notif_2',
    'notif_3',
    'notif_4',
  };

  bool _initialized = false;
  int _nextMutationId = 0;
  SharedPreferences? _prefs;
  Database? _sqlite;

  final List<UserModel> readers = [];
  final List<BookModel> books = [];
  final List<LibraryEntryModel> libraryEntries = [];
  final List<StoreListingModel> listings = [];
  final List<PostModel> posts = [];
  final List<NotificationModel> notifications = [];
  final List<Map<String, dynamic>> pendingMutations = [];
  String? libraryCacheOwnerId;
  String? notificationCacheOwnerId;

  bool get isSqliteActive => _sqlite != null;

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    await _initSqliteIfSupported();
    await _loadPersistedSnapshot();
    _initialized = true;
  }

  Future<void> _initSqliteIfSupported() async {
    if (kIsWeb) return;
    final isMobile = defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (!isMobile) return;
    try {
      final dbDir = await getDatabasesPath();
      final dbPath = p.join(dbDir, 'bookhive_local.db');
      _sqlite = await openDatabase(
        dbPath,
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS local_collections (
              key TEXT PRIMARY KEY,
              payload TEXT NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS pending_mutations (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              type TEXT NOT NULL,
              book_id TEXT,
              payload TEXT NOT NULL,
              created_at INTEGER NOT NULL
            )
          ''');
        },
      );
    } catch (_) {
      _sqlite = null;
    }
  }

  Future<void> _loadPersistedSnapshot() async {
    String? rawSnapshot;
    if (_sqlite != null) {
      final rows = await _sqlite!.query(
        'local_collections',
        where: 'key = ?',
        whereArgs: ['snapshot'],
      );
      if (rows.isNotEmpty) {
        rawSnapshot = rows.first['payload'] as String?;
      }
      final mutRows =
          await _sqlite!.query('pending_mutations', orderBy: 'id ASC');
      pendingMutations
        ..clear()
        ..addAll(mutRows.map((r) => {
              'localId': r['id'],
              'type': r['type'],
              'bookId': r['book_id'],
              'payload': jsonDecode(r['payload'] as String),
            }));
    } else {
      rawSnapshot = _prefs?.getString(_kSnapshotKey);
      final rawMuts = _prefs?.getString(_kMutationsKey);
      if (rawMuts != null) {
        final decoded = jsonDecode(rawMuts) as List<dynamic>;
        pendingMutations
          ..clear()
          ..addAll(decoded.map((item) {
            final mutation = Map<String, dynamic>.from(item as Map);
            mutation['localId'] ??= ++_nextMutationId;
            return mutation;
          }));
      }
    }

    if (rawSnapshot == null || rawSnapshot.isEmpty) {
      await persistAll();
      return;
    }
    try {
      final map = jsonDecode(rawSnapshot) as Map<String, dynamic>;
      _hydrateFromMap(map);
      _removeLegacyDemoData();
      await persistAll();
    } on FormatException {
      rethrow;
    }
  }

  void _hydrateFromMap(Map<String, dynamic> map) {
    if (map['readers'] is List) {
      readers
        ..clear()
        ..addAll((map['readers'] as List)
            .map((e) => UserModel.fromJson(e as Map<String, dynamic>)));
    }
    if (map['books'] is List) {
      books
        ..clear()
        ..addAll((map['books'] as List)
            .map((e) => BookModel.fromJson(e as Map<String, dynamic>)));
    }
    if (map['library'] is List) {
      libraryEntries
        ..clear()
        ..addAll((map['library'] as List)
            .map((e) => LibraryEntryModel.fromJson(e as Map<String, dynamic>)));
    }
    if (map['listings'] is List) {
      listings
        ..clear()
        ..addAll((map['listings'] as List)
            .map((e) => StoreListingModel.fromJson(e as Map<String, dynamic>)));
    }
    if (map['posts'] is List) {
      posts
        ..clear()
        ..addAll((map['posts'] as List)
            .map((e) => PostModel.fromJson(e as Map<String, dynamic>)));
    }
    if (map['notifications'] is List) {
      notifications
        ..clear()
        ..addAll((map['notifications'] as List)
            .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>)));
    }
    libraryCacheOwnerId = map['libraryCacheOwnerId'] as String?;
    notificationCacheOwnerId = map['notificationCacheOwnerId'] as String?;
  }

  void _removeLegacyDemoData() {
    readers.removeWhere((reader) => _legacyDemoUserIds.contains(reader.id));
    books.removeWhere((book) => _legacyDemoBookIds.contains(book.id));
    libraryEntries.removeWhere(
      (entry) => _legacyDemoBookIds.contains(entry.book.id),
    );
    listings.removeWhere(
      (listing) => _legacyDemoListingIds.contains(listing.id),
    );
    posts.removeWhere((post) => _legacyDemoPostIds.contains(post.id));
    notifications.removeWhere(
        (notification) => _legacyDemoNotificationIds.contains(notification.id));
  }

  Future<void> persistAll() async {
    final payload = jsonEncode({
      'readers': readers.map((e) => e.toJson()).toList(),
      'books': books.map((e) => e.toJson()).toList(),
      'library': libraryEntries.map((e) => e.toJson()).toList(),
      'listings': listings.map((e) => e.toJson()).toList(),
      'posts': posts.map((e) => e.toJson()).toList(),
      'notifications': notifications.map((e) => e.toJson()).toList(),
      'libraryCacheOwnerId': libraryCacheOwnerId,
      'notificationCacheOwnerId': notificationCacheOwnerId,
    });
    if (_sqlite != null) {
      await _sqlite!.insert(
        'local_collections',
        {
          'key': 'snapshot',
          'payload': payload,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await _prefs?.setString(_kSnapshotKey, payload);
  }

  Future<void> applyServerSnapshot(Map<String, dynamic> snapshot) async {
    _hydrateFromMap(snapshot);
    await persistAll();
  }

  Future<void> enqueueMutation({
    required String type,
    String? bookId,
    required Map<String, dynamic> payload,
  }) async {
    final mutation = <String, dynamic>{
      'type': type,
      if (bookId != null) 'bookId': bookId,
      'payload': payload,
    };
    if (_sqlite != null) {
      mutation['localId'] = await _sqlite!.insert('pending_mutations', {
        'type': type,
        'book_id': bookId,
        'payload': jsonEncode(payload),
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    } else {
      mutation['localId'] = ++_nextMutationId;
    }
    pendingMutations.add(mutation);
    if (_sqlite == null) {
      await _prefs?.setString(_kMutationsKey, jsonEncode(pendingMutations));
    }
  }

  Future<void> removePendingMutation(int localId) async {
    pendingMutations.removeWhere(
      (mutation) => mutation['localId'] == localId,
    );
    if (_sqlite != null) {
      await _sqlite!.delete(
        'pending_mutations',
        where: 'id = ?',
        whereArgs: [localId],
      );
    } else {
      await _prefs?.setString(_kMutationsKey, jsonEncode(pendingMutations));
    }
  }

  Future<void> replaceLocalNoteId(
    String localNoteId,
    Map<String, dynamic> remoteNote,
  ) async {
    final remoteId = remoteNote['id'] as String;
    for (var entryIndex = 0; entryIndex < libraryEntries.length; entryIndex++) {
      final entry = libraryEntries[entryIndex];
      final notes = entry.notes.map((note) {
        if (note.id != localNoteId) return note;
        return ReadingNote(
          id: remoteId,
          bookId: note.bookId,
          pageNumber: note.pageNumber,
          text: note.text,
          dateLabel: note.dateLabel,
          isPrivate: note.isPrivate,
        );
      }).toList();
      if (notes.any((note) => note.id == remoteId)) {
        libraryEntries[entryIndex] = entry.copyWith(notes: notes);
      }
    }

    for (final mutation in pendingMutations) {
      final payload = mutation['payload'];
      if (payload is Map && payload['id'] == localNoteId) {
        payload['id'] = remoteId;
        if (_sqlite != null) {
          await _sqlite!.update(
            'pending_mutations',
            {'payload': jsonEncode(payload)},
            where: 'id = ?',
            whereArgs: [mutation['localId']],
          );
        }
      }
    }
    await persistAll();
    if (_sqlite == null) {
      await _prefs?.setString(_kMutationsKey, jsonEncode(pendingMutations));
    }
  }

  Future<void> replaceLocalListingId(String localId, String remoteId) async {
    for (var index = 0; index < listings.length; index++) {
      if (listings[index].id == localId) {
        final json = listings[index].toJson()..['id'] = remoteId;
        listings[index] = StoreListingModel.fromJson(json);
      }
    }
    await _replaceQueuedReferences(localId, remoteId, const {'id'});
  }

  Future<void> _replaceQueuedReferences(
    String localId,
    String remoteId,
    Set<String> fields,
  ) async {
    for (final mutation in pendingMutations) {
      final payload = mutation['payload'];
      if (payload is! Map) continue;
      var changed = false;
      for (final field in fields) {
        if (payload[field] == localId) {
          payload[field] = remoteId;
          changed = true;
        }
      }
      if (changed && _sqlite != null) {
        await _sqlite!.update(
          'pending_mutations',
          {'payload': jsonEncode(payload)},
          where: 'id = ?',
          whereArgs: [mutation['localId']],
        );
      }
    }
    await persistAll();
    if (_sqlite == null) {
      await _prefs?.setString(_kMutationsKey, jsonEncode(pendingMutations));
    }
  }

  Future<void> clearPendingMutations() async {
    pendingMutations.clear();
    if (_sqlite != null) {
      await _sqlite!.delete('pending_mutations');
    }
    await _prefs?.remove(_kMutationsKey);
  }
}
