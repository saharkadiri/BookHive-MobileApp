import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
  static const _kLoggedInKey = 'bookhive_logged_in';
  static const _kUserNameKey = 'bookhive_user_name';
  static const _kUserEmailKey = 'bookhive_user_email';
  static const _kSnapshotKey = 'bookhive_local_snapshot_v1';
  static const _kMutationsKey = 'bookhive_pending_mutations_v1';

  bool _initialized = false;
  SharedPreferences? _prefs;
  Database? _sqlite;

  late UserModel currentUser;
  final List<UserModel> readers = [];
  final List<BookModel> books = [];
  final List<LibraryEntryModel> libraryEntries = [];
  final List<StoreListingModel> listings = [];
  final List<PostModel> posts = [];
  final List<NotificationModel> notifications = [];
  final List<Map<String, dynamic>> pendingMutations = [];

  bool get isSqliteActive => _sqlite != null;

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    _seedInitialData();
    await _initSqliteIfSupported();
    await _loadPersistedSnapshot();

    final savedName = _prefs?.getString(_kUserNameKey);
    final savedEmail = _prefs?.getString(_kUserEmailKey);
    if (savedName != null && savedName.isNotEmpty) {
      currentUser = currentUser.copyWith(
        fullName: savedName,
        email: savedEmail ?? currentUser.email,
      );
    }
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
          ..addAll(decoded.cast<Map<String, dynamic>>());
      }
    }

    if (rawSnapshot == null || rawSnapshot.isEmpty) {
      await persistAll();
      return;
    }
    try {
      final map = jsonDecode(rawSnapshot) as Map<String, dynamic>;
      _hydrateFromMap(map);
    } catch (_) {
      // Keep seeded data if snapshot is malformed
    }
  }

  void _hydrateFromMap(Map<String, dynamic> map) {
    if (map['currentUser'] is Map<String, dynamic>) {
      currentUser =
          UserModel.fromJson(map['currentUser'] as Map<String, dynamic>);
    }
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
  }

  Future<void> persistAll() async {
    final payload = jsonEncode({
      'currentUser': currentUser.toJson(),
      'readers': readers.map((e) => e.toJson()).toList(),
      'books': books.map((e) => e.toJson()).toList(),
      'library': libraryEntries.map((e) => e.toJson()).toList(),
      'listings': listings.map((e) => e.toJson()).toList(),
      'posts': posts.map((e) => e.toJson()).toList(),
      'notifications': notifications.map((e) => e.toJson()).toList(),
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
    pendingMutations.add({
      'type': type,
      if (bookId != null) 'bookId': bookId,
      'payload': payload,
    });
    if (_sqlite != null) {
      await _sqlite!.insert('pending_mutations', {
        'type': type,
        'book_id': bookId,
        'payload': jsonEncode(payload),
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    } else {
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

  bool get isLoggedIn => _prefs?.getBool(_kLoggedInKey) ?? false;

  Future<void> saveSession(UserModel user) async {
    currentUser = user;
    await _prefs?.setBool(_kLoggedInKey, true);
    await _prefs?.setString(_kUserNameKey, user.fullName);
    await _prefs?.setString(_kUserEmailKey, user.email);
    await persistAll();
  }

  Future<void> clearSession() async {
    await _prefs?.setBool(_kLoggedInKey, false);
  }

  void _seedInitialData() {
    currentUser = const UserModel(
      id: 'u_lina',
      fullName: 'Lina Noui',
      username: 'linareads',
      email: 'lina.noui@bookhive.dz',
      phone: '+213 551 23 45 67',
      bio: 'Finding magic between the pages.',
      city: 'Algiers',
      memberSinceYear: 2023,
      favoriteGenres: ['Literary Fiction', 'Fantasy', 'Historical'],
      sellerRating: 4.9,
      sellerReviewCount: 28,
      booksSold: 14,
      responseRate: '99%',
      avgReplyTime: '<1 hr',
    );

    readers
      ..clear()
      ..addAll([
        const UserModel(
          id: 'u_nina',
          fullName: 'Nina Patel',
          username: 'ninapatel',
          email: 'nina@bookhive.dz',
          phone: '+213 558 44 10 22',
          bio: 'Classics, quiet mornings & marginal notes.',
          city: 'Algiers',
          memberSinceYear: 2022,
          favoriteGenres: ['Fiction', 'Contemporary', 'Classics'],
          sellerRating: 4.9,
          sellerReviewCount: 128,
          booksSold: 34,
          responseRate: '98%',
          avgReplyTime: '<1 hr',
          ratingBreakdown: {5: 89, 4: 8, 3: 2, 2: 1, 1: 0},
          recentFeedback: [
            UserFeedback(
              id: 'uf1',
              reviewerName: 'Sarah K.',
              reviewerInitials: 'SK',
              city: 'Oran',
              timeAgo: '3 days ago',
              rating: 5,
              comment:
                  'Fast shipping, book was exactly as described. Nina was super responsive and packed it beautifully. Will definitely buy again!',
            ),
            UserFeedback(
              id: 'uf2',
              reviewerName: 'Amira M.',
              reviewerInitials: 'AM',
              city: 'Algiers',
              timeAgo: '1 week ago',
              rating: 5,
              comment:
                  'Great experience. Book was in perfect condition, better than the photos. Highly recommend Nina as a seller.',
            ),
            UserFeedback(
              id: 'uf3',
              reviewerName: 'Lina B.',
              reviewerInitials: 'LB',
              city: 'Constantine',
              timeAgo: '2 weeks ago',
              rating: 4,
              comment:
                  'Good overall, arrived a day later than expected but Nina kept me updated. Book was clean and well-kept.',
            ),
          ],
        ),
        const UserModel(
          id: 'u_sarah',
          fullName: 'Sarah K.',
          username: 'sarahreads',
          email: 'sarah@bookhive.dz',
          phone: '+213 661 88 21 09',
          bio: 'A little fantasy, a lot of tea.',
          city: 'Oran',
          memberSinceYear: 2023,
          favoriteGenres: ['Fantasy', 'Mystery'],
          sellerRating: 4.8,
          sellerReviewCount: 42,
          booksSold: 19,
          responseRate: '96%',
          avgReplyTime: '~2 hr',
          ratingBreakdown: {5: 82, 4: 14, 3: 3, 2: 1, 1: 0},
          recentFeedback: [
            UserFeedback(
              id: 'uf4',
              reviewerName: 'Nadia Amrane',
              reviewerInitials: 'NA',
              city: 'Algiers',
              timeAgo: '5 days ago',
              rating: 5,
              comment:
                  'Smooth book exchange! Friendly reader and the hardcover copy was spotless.',
            ),
          ],
        ),
        const UserModel(
          id: 'u_nadia',
          fullName: 'Nadia Amrane',
          username: 'nadia_books',
          email: 'nadia@bookhive.dz',
          phone: '+213 770 19 33 44',
          bio: 'Sharing pre-loved books in Algiers.',
          city: 'Algiers',
          memberSinceYear: 2024,
          favoriteGenres: ['Satire', 'Literary Fiction'],
          sellerRating: 4.9,
          sellerReviewCount: 67,
          booksSold: 22,
          responseRate: '97%',
          avgReplyTime: '<1 hr',
          ratingBreakdown: {5: 86, 4: 10, 3: 3, 2: 1, 1: 0},
          recentFeedback: [
            UserFeedback(
              id: 'uf5',
              reviewerName: 'Yacine B.',
              reviewerInitials: 'YB',
              city: 'Oran',
              timeAgo: '1 week ago',
              rating: 5,
              comment:
                  'Super easy handover in Algiers center. Great recommendations too!',
            ),
          ],
        ),
        currentUser,
      ]);

    const yellowface = BookModel(
      id: 'b_yellowface',
      title: 'Yellowface',
      author: 'R. F. Kuang',
      description:
          'When Athena Liu dies in a freak accident, June Hayward steals her unpublished manuscript and publishes it as her own. A razor-sharp satire of ambition, publishing, and identity.',
      genre: 'Fiction',
      tags: ['Contemporary', 'Satire'],
      language: 'English',
      year: 2023,
      pages: 336,
      averageRating: 4.3,
      ratingCount: 248,
      ratingBreakdown: {5: 52, 4: 31, 3: 12, 2: 4, 1: 1},
      lowestPriceDa: 950,
      badgeText: 'MOST LOVED',
      coverStartColor: Color(0xFFF6C619),
      coverEndColor: Color(0xFFD69F10),
      coverTextColor: Color(0xFF1F160A),
      reviews: [
        BookReview(
          id: 'r1',
          bookId: 'b_yellowface',
          authorName: 'Sarah K.',
          authorInitials: 'SK',
          city: 'Oran',
          rating: 5,
          comment:
              'Sharp, uncomfortable and impossible to put down. The unreliable narrator is brilliantly written.',
          timeAgo: '3 days ago',
        ),
        BookReview(
          id: 'r2',
          bookId: 'b_yellowface',
          authorName: 'Amira M.',
          authorInitials: 'AM',
          city: 'Algiers',
          rating: 4,
          comment:
              'A clever take on ambition and publishing. I kept thinking about the ending long after I finished.',
          timeAgo: '1 week ago',
        ),
      ],
    );

    const beeSting = BookModel(
      id: 'b_beesting',
      title: 'The Bee Sting',
      author: 'Paul Murray',
      description:
          'A sweeping, tragicomic Irish family saga tracing the Barnes family as old secrets catch up with them.',
      genre: 'Fiction',
      tags: ['Contemporary', 'Literary'],
      language: 'English',
      year: 2023,
      pages: 656,
      averageRating: 4.8,
      ratingCount: 67,
      ratingBreakdown: {5: 68, 4: 22, 3: 7, 2: 2, 1: 1},
      lowestPriceDa: 2200,
      badgeText: 'FOR SALE',
      coverStartColor: Color(0xFF28594B),
      coverEndColor: Color(0xFF1A3A31),
      reviews: [
        BookReview(
          id: 'r3',
          bookId: 'b_beesting',
          authorName: 'Nadia Amrane',
          authorInitials: 'NA',
          city: 'Algiers',
          rating: 5,
          comment:
              'Funny, heartbreaking, and impossible to forget. Worth every single page.',
          timeAgo: '5 days ago',
        ),
      ],
    );

    const honeySpice = BookModel(
      id: 'b_honeyspice',
      title: 'Honey & Spice',
      author: 'Bolu Babalola',
      description:
          'Kiki Banjo is a sharp-tongued student radio host whose fake-dating pact turns into the romance she never saw coming.',
      genre: 'Romance',
      tags: ['Romance', 'Contemporary'],
      language: 'English',
      year: 2022,
      pages: 384,
      averageRating: 4.5,
      ratingCount: 50,
      ratingBreakdown: {5: 58, 4: 28, 3: 10, 2: 3, 1: 1},
      lowestPriceDa: 1500,
      badgeText: 'FOR SALE',
      coverStartColor: Color(0xFFD9958F),
      coverEndColor: Color(0xFFB56B65),
      coverTextColor: Color(0xFF2B1412),
    );

    const midnightLibrary = BookModel(
      id: 'b_midnight',
      title: 'The Midnight Library',
      author: 'Matt Haig',
      description:
          'Between life and death there is a library where every book provides a chance to try another life you could have lived.',
      genre: 'Fiction',
      tags: ['Fiction', 'Fantasy'],
      language: 'English',
      year: 2020,
      pages: 320,
      averageRating: 4.2,
      ratingCount: 192,
      lowestPriceDa: 1350,
      coverStartColor: Color(0xFF21425A),
      coverEndColor: Color(0xFF152A3B),
    );

    const greatGatsby = BookModel(
      id: 'b_gatsby',
      title: 'The Great Gatsby',
      author: 'F. Scott Fitzgerald',
      description:
          'A shimmering portrait of the Jazz Age, wealth, illusion, and the relentless pursuit of the American Dream.',
      genre: 'Fiction',
      tags: ['Classic', 'Historical'],
      language: 'English',
      year: 1925,
      pages: 180,
      averageRating: 4.5,
      ratingCount: 410,
      coverStartColor: Color(0xFF1B5237),
      coverEndColor: Color(0xFF123624),
    );

    const starlessSea = BookModel(
      id: 'b_starless',
      title: 'The Starless Sea',
      author: 'Erin Morgenstern',
      description:
          'Graduate student Zachary Ezra Rawlins discovers a mysterious book hidden in the stacks of his university library.',
      genre: 'Fantasy',
      tags: ['Fantasy', 'Magical Realism'],
      language: 'English',
      year: 2019,
      pages: 498,
      averageRating: 4.1,
      ratingCount: 134,
      coverStartColor: Color(0xFF1E5649),
      coverEndColor: Color(0xFF123830),
    );

    const atlasSix = BookModel(
      id: 'b_atlas',
      title: 'The Atlas Six',
      author: 'Olivie Blake',
      description:
          'Six uniquely talented magicians are invited to compete for a place in the secretive Alexandrian Society.',
      genre: 'Fantasy',
      tags: ['Dark Academia', 'Fantasy'],
      language: 'English',
      year: 2020,
      pages: 374,
      averageRating: 3.8,
      ratingCount: 98,
      coverStartColor: Color(0xFF5D3487),
      coverEndColor: Color(0xFF3E1F5E),
    );

    const familyUpstairs = BookModel(
      id: 'b_family',
      title: 'The Family Upstairs',
      author: 'Lisa Jewell',
      description:
          'On her twenty-fifth birthday, Libby Jones inherits a Chelsea mansion and unravels the dark mystery of her birth family.',
      genre: 'Mystery',
      tags: ['Mystery', 'Thriller'],
      language: 'English',
      year: 2019,
      pages: 352,
      averageRating: 4.0,
      ratingCount: 88,
      coverStartColor: Color(0xFF423A52),
      coverEndColor: Color(0xFF282233),
    );

    const circe = BookModel(
      id: 'b_circe',
      title: 'Circe',
      author: 'Madeline Miller',
      description:
          'Banished to a deserted island, the goddess Circe hones her occult craft and crosses paths with mortals and gods alike.',
      genre: 'Fantasy',
      tags: ['Mythology', 'Historical'],
      language: 'English',
      year: 2018,
      pages: 400,
      averageRating: 4.7,
      ratingCount: 310,
      lowestPriceDa: 1650,
      coverStartColor: Color(0xFFA36E16),
      coverEndColor: Color(0xFF734A0A),
    );

    const nightingale = BookModel(
      id: 'b_nightingale',
      title: 'The Nightingale',
      author: 'Kristin Hannah',
      description:
          'Two sisters in World War II France embark on dangerous paths toward survival, love, and freedom.',
      genre: 'Historical',
      tags: ['Historical', 'Fiction'],
      language: 'French',
      year: 2015,
      pages: 440,
      averageRating: 4.8,
      ratingCount: 276,
      coverStartColor: Color(0xFF6B3573),
      coverEndColor: Color(0xFF47204D),
    );

    const normalPeople = BookModel(
      id: 'b_normal',
      title: 'Normal People',
      author: 'Sally Rooney',
      description:
          'Connell and Marianne weave in and out of each other’s lives from small-town Ireland to Trinity College Dublin.',
      genre: 'Romance',
      tags: ['Contemporary', 'Romance'],
      language: 'English',
      year: 2018,
      pages: 273,
      averageRating: 4.1,
      ratingCount: 204,
      coverStartColor: Color(0xFF245C68),
      coverEndColor: Color(0xFF163D45),
    );

    const educated = BookModel(
      id: 'b_educated',
      title: 'Educated',
      author: 'Tara Westover',
      description:
          'An unforgettable memoir about a young girl who leaves her survivalist family in the mountains of Idaho to earn a PhD.',
      genre: 'Nonfiction',
      tags: ['Memoir', 'Nonfiction'],
      language: 'English',
      year: 2018,
      pages: 334,
      averageRating: 4.6,
      ratingCount: 260,
      coverStartColor: Color(0xFF394B2A),
      coverEndColor: Color(0xFF233018),
    );

    const hatingGame = BookModel(
      id: 'b_hating',
      title: 'The Hating Game',
      author: 'Sally Thorne',
      description:
          'Executive assistants Lucy and Joshua play an escalating workplace rivalry game as they compete for the same promotion.',
      genre: 'Romance',
      tags: ['Romance', 'Comedy'],
      language: 'French',
      year: 2016,
      pages: 384,
      averageRating: 4.2,
      ratingCount: 185,
      coverStartColor: Color(0xFF8C3121),
      coverEndColor: Color(0xFF611E13),
    );

    const littleWomen = BookModel(
      id: 'b_littlewomen',
      title: 'Little Women',
      author: 'Louisa May Alcott',
      description:
          'The beloved story of the four March sisters growing up in nineteenth-century New England.',
      genre: 'Fiction',
      tags: ['Classic', 'Historical'],
      language: 'Arabic',
      year: 1868,
      pages: 449,
      averageRating: 4.4,
      ratingCount: 340,
      coverStartColor: Color(0xFF7D3348),
      coverEndColor: Color(0xFF521E2D),
    );

    books
      ..clear()
      ..addAll([
        yellowface,
        beeSting,
        honeySpice,
        midnightLibrary,
        greatGatsby,
        starlessSea,
        atlasSix,
        familyUpstairs,
        circe,
        nightingale,
        normalPeople,
        educated,
        hatingGame,
        littleWomen,
      ]);

    libraryEntries
      ..clear()
      ..addAll([
        const LibraryEntryModel(
          book: midnightLibrary,
          status: ReadingStatus.reading,
          currentPage: 120,
          chapterLabel: 'Chapter 9',
          lastReadLabel: 'Last read yesterday',
          notes: [
            ReadingNote(
              id: 'n_1',
              bookId: 'b_midnight',
              pageNumber: 120,
              text:
                  "I'm noticing how Nora's idea of a good life keeps changing. Curious what she chooses next.",
              dateLabel: 'Yesterday',
            ),
            ReadingNote(
              id: 'n_2',
              bookId: 'b_midnight',
              pageNumber: 82,
              text:
                  'The different possibilities make me think about the small choices I usually overlook.',
              dateLabel: 'Oct 28',
            ),
          ],
        ),
        const LibraryEntryModel(
          book: greatGatsby,
          status: ReadingStatus.finished,
          currentPage: 180,
          finishedDateLabel: 'Oct 24',
          personalRating: 5,
          notes: [
            ReadingNote(
              id: 'n_3',
              bookId: 'b_gatsby',
              pageNumber: 174,
              text:
                  'The green light symbolism hits differently at the very end. Timeless prose.',
              dateLabel: 'Oct 24',
            ),
          ],
        ),
        const LibraryEntryModel(
          book: hatingGame,
          status: ReadingStatus.finished,
          currentPage: 384,
          finishedDateLabel: 'Oct 9',
          personalRating: 4,
        ),
        const LibraryEntryModel(
          book: nightingale,
          status: ReadingStatus.finished,
          currentPage: 440,
          finishedDateLabel: 'Sep 14',
          personalRating: 5,
        ),
        const LibraryEntryModel(
          book: circe,
          status: ReadingStatus.finished,
          currentPage: 400,
          finishedDateLabel: 'Aug 28',
          personalRating: 5,
          notes: [
            ReadingNote(
              id: 'n_4',
              bookId: 'b_circe',
              pageNumber: 210,
              text:
                  '"But in a solitary life, there are rare moments when another soul dips near yours."',
              dateLabel: 'Aug 25',
            ),
          ],
        ),
        const LibraryEntryModel(
          book: normalPeople,
          status: ReadingStatus.finished,
          currentPage: 273,
          finishedDateLabel: 'Aug 11',
          personalRating: 4,
        ),
        const LibraryEntryModel(
          book: littleWomen,
          status: ReadingStatus.finished,
          currentPage: 449,
          finishedDateLabel: 'Jul 30',
          personalRating: 4,
        ),
        const LibraryEntryModel(
          book: educated,
          status: ReadingStatus.finished,
          currentPage: 334,
          finishedDateLabel: 'Jun 25',
          personalRating: 5,
        ),
        const LibraryEntryModel(
          book: starlessSea,
          status: ReadingStatus.wantToRead,
        ),
        const LibraryEntryModel(
          book: atlasSix,
          status: ReadingStatus.wantToRead,
        ),
        const LibraryEntryModel(
          book: familyUpstairs,
          status: ReadingStatus.wantToRead,
        ),
      ]);

    listings
      ..clear()
      ..addAll([
        const StoreListingModel(
          id: 'l_1',
          bookId: 'b_yellowface',
          title: 'Yellowface',
          author: 'R. F. Kuang',
          description:
              'A gently read paperback in excellent condition. Clean pages, no notes or highlights, with only minimal shelf wear.',
          genre: 'Fiction',
          condition: 'Like new',
          type: ListingType.sale,
          priceDa: 1200,
          sellerId: 'u_nina',
          sellerName: 'Nina Patel',
          sellerUsername: 'ninapatel',
          sellerCity: 'Algiers',
          sellerPhone: '+213 558 44 10 22',
          sellerRating: 4.9,
          sellerReviewCount: 128,
          coverStartColor: Color(0xFFF6C619),
          coverEndColor: Color(0xFFD69F10),
          coverTextColor: Color(0xFF1F160A),
        ),
        const StoreListingModel(
          id: 'l_2',
          bookId: 'b_yellowface',
          title: 'Yellowface',
          author: 'R. F. Kuang',
          description:
              'Read once carefully. Light crease on spine, crisp clean pages.',
          genre: 'Fiction',
          condition: 'Good',
          type: ListingType.sale,
          priceDa: 950,
          sellerId: 'u_sarah',
          sellerName: 'Sarah K.',
          sellerUsername: 'sarahreads',
          sellerCity: 'Oran',
          sellerPhone: '+213 661 88 21 09',
          sellerRating: 4.8,
          sellerReviewCount: 42,
          coverStartColor: Color(0xFFF6C619),
          coverEndColor: Color(0xFFD69F10),
          coverTextColor: Color(0xFF1F160A),
        ),
        const StoreListingModel(
          id: 'l_3',
          bookId: 'b_yellowface',
          title: 'Yellowface',
          author: 'R. F. Kuang',
          description: 'Brand new unread gift copy in paperback edition.',
          genre: 'Fiction',
          condition: 'New',
          type: ListingType.sale,
          priceDa: 1500,
          sellerId: 'u_nadia',
          sellerName: 'Nadia Amrane',
          sellerUsername: 'nadia_books',
          sellerCity: 'Algiers',
          sellerPhone: '+213 770 19 33 44',
          sellerRating: 4.9,
          sellerReviewCount: 67,
          coverStartColor: Color(0xFFF6C619),
          coverEndColor: Color(0xFFD69F10),
          coverTextColor: Color(0xFF1F160A),
        ),
        const StoreListingModel(
          id: 'l_4',
          bookId: 'b_beesting',
          title: 'The Bee Sting',
          author: 'Paul Murray',
          description:
              'A paperback with light wear on the spine. All pages are intact and unmarked. Ready for its next reader.',
          genre: 'Fiction',
          condition: 'Good',
          type: ListingType.exchange,
          exchangeNote: 'Looking for fantasy',
          sellerId: 'u_nina',
          sellerName: 'Nina Patel',
          sellerUsername: 'ninapatel',
          sellerCity: 'Algiers',
          sellerPhone: '+213 558 44 10 22',
          sellerRating: 4.9,
          sellerReviewCount: 28,
          coverStartColor: Color(0xFF28594B),
          coverEndColor: Color(0xFF1A3A31),
        ),
        const StoreListingModel(
          id: 'l_5',
          bookId: 'b_honeyspice',
          title: 'Honey & Spice',
          author: 'Bolu Babalola',
          description:
              'Clean pages and light wear on the corners. No annotations.',
          genre: 'Romance',
          condition: 'Good',
          type: ListingType.sale,
          priceDa: 1500,
          sellerId: 'u_lina',
          sellerName: 'Lina Noui',
          sellerUsername: 'linareads',
          sellerCity: 'Algiers',
          sellerPhone: '+213 551 23 45 67',
          sellerRating: 4.9,
          sellerReviewCount: 28,
          coverStartColor: Color(0xFFD9958F),
          coverEndColor: Color(0xFFB56B65),
          coverTextColor: Color(0xFF2B1412),
        ),
        const StoreListingModel(
          id: 'l_6',
          bookId: 'b_beesting',
          title: 'The Bee Sting',
          author: 'Paul Murray',
          description:
              "A well-loved copy with all pages intact. I'd love to swap it for my next fantasy read.",
          genre: 'Fantasy',
          condition: 'Good',
          type: ListingType.exchange,
          exchangeNote: 'Looking for fantasy',
          sellerId: 'u_lina',
          sellerName: 'Lina Noui',
          sellerUsername: 'linareads',
          sellerCity: 'Algiers',
          sellerPhone: '+213 551 23 45 67',
          sellerRating: 4.9,
          sellerReviewCount: 28,
          coverStartColor: Color(0xFF28594B),
          coverEndColor: Color(0xFF1A3A31),
        ),
      ]);

    posts
      ..clear()
      ..addAll([
        const PostModel(
          id: 'p_1',
          authorId: 'u_nadia',
          authorName: 'Nadia Amrane',
          authorInitials: 'NA',
          timeAgo: '12 min',
          text:
              "Finished Yellowface last night and I still can't decide who I was rooting for. The satire is so sharp. Has anyone else read it?",
          taggedBookId: 'b_yellowface',
          taggedBookTitle: 'Yellowface',
          likesCount: 35,
          comments: [
            PostComment(
              id: 'c1',
              authorName: 'Lina Noui',
              authorInitials: 'LN',
              text: 'Yes!! That ending left me speechless.',
              timeAgo: '8 min',
            ),
            PostComment(
              id: 'c2',
              authorName: 'Sarah K.',
              authorInitials: 'SK',
              text: 'R.F. Kuang never misses.',
              timeAgo: '4 min',
            ),
          ],
        ),
        const PostModel(
          id: 'p_2',
          authorId: 'u_amine',
          authorName: 'Amine M.',
          authorInitials: 'AM',
          timeAgo: '2 hr',
          text:
              "Do you ever slow down near the end of a story because you're not ready to leave it yet? That was me all morning.",
          likesCount: 21,
          comments: [
            PostComment(
              id: 'c3',
              authorName: 'Nina Patel',
              authorInitials: 'NP',
              text: 'Every single time with fantasy trilogies!',
              timeAgo: '1 hr',
            ),
          ],
        ),
        const PostModel(
          id: 'p_3',
          authorId: 'u_lina',
          authorName: 'Lina Noui',
          authorInitials: 'LN',
          timeAgo: 'Today · You',
          text:
              "Hot take: a five-star book doesn't have to be perfect. Sometimes it just has to find you at exactly the right moment.",
          likesCount: 48,
          comments: [
            PostComment(
              id: 'c4',
              authorName: 'Amine M.',
              authorInitials: 'AM',
              text: '100% agree. Timing changes everything.',
              timeAgo: '3 hr',
            ),
          ],
        ),
        const PostModel(
          id: 'p_5',
          authorId: 'u_lina',
          authorName: 'Lina Noui',
          authorInitials: 'LN',
          timeAgo: 'Yesterday · You',
          text:
              'Halfway through The Midnight Library and already filling margins with sticky tabs. Highly recommend for a rainy weekend.',
          taggedBookId: 'b_midnight',
          taggedBookTitle: 'The Midnight Library',
          likesCount: 29,
        ),
        const PostModel(
          id: 'p_4',
          authorId: 'u_sarah',
          authorName: 'Sarah K.',
          authorInitials: 'SK',
          timeAgo: '4 hr',
          text:
              'Just swapped my paperback of The Night Circus for Circe on BookHive Store. Best decision this week!',
          taggedBookId: 'b_circe',
          taggedBookTitle: 'Circe',
          likesCount: 19,
        ),
      ]);

    notifications
      ..clear()
      ..addAll([
        const NotificationModel(
          id: 'notif_1',
          type: NotificationType.exchangeAccepted,
          groupLabel: 'TODAY',
          actorInitials: 'AM',
          actorName: 'Amine',
          bodyPrefix: ' accepted your exchange offer for ',
          primaryBold: 'The Midnight Library',
          middleText: ' and ',
          secondaryBold: 'The Atlas Six',
          bodySuffix: '.',
          categoryTag: 'CONTACT',
          actionLabel: 'contact them at  +213 559 12 01 47',
          contactPhone: '+213 559 12 01 47',
          targetBookId: 'b_midnight',
          isRead: false,
        ),
        const NotificationModel(
          id: 'notif_2',
          type: NotificationType.exchangeProposal,
          groupLabel: 'TODAY',
          actorInitials: 'SK',
          actorName: 'Sarah K.',
          bodyPrefix: ' proposed an exchange for ',
          primaryBold: 'The Night Circus',
          middleText: ' and ',
          secondaryBold: 'Yellowface',
          bodySuffix: '.',
          categoryTag: 'PROPOSAL',
          actionLabel: 'view proposal',
          targetBookId: 'b_yellowface',
          contactPhone: '+213 661 88 21 09',
          proposalNote:
              "Hi Lina! Would you like to swap Yellowface for my copy of The Night Circus? It's in good condition.",
          isRead: false,
        ),
        const NotificationModel(
          id: 'notif_3',
          type: NotificationType.listingSaved,
          groupLabel: 'YESTERDAY',
          actorInitials: 'HB',
          actorName: 'Your listing ',
          bodyPrefix: '',
          primaryBold: 'The Bee Sting',
          bodySuffix: ' was saved by 5 readers.',
          timeAgo: '18 hr ago',
          targetListingId: 'l_6',
          isRead: true,
        ),
        const NotificationModel(
          id: 'notif_4',
          type: NotificationType.reviewLiked,
          groupLabel: 'YESTERDAY',
          actorInitials: 'NA',
          actorName: 'Nadia',
          bodyPrefix: ' liked your review of ',
          primaryBold: 'Yellowface',
          bodySuffix: '.',
          timeAgo: '1 day ago',
          targetBookId: 'b_yellowface',
          isRead: true,
        ),
      ]);
  }
}
