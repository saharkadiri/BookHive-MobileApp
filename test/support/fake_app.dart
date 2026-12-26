import 'dart:convert';

import 'package:bookhive_mvp/app.dart';
import 'package:bookhive_mvp/core/database/db_helper.dart';
import 'package:bookhive_mvp/core/services/media_service.dart';
import 'package:bookhive_mvp/core/services/reading_reminders.dart';
import 'package:bookhive_mvp/core/services/service_locator.dart';
import 'package:bookhive_mvp/core/services/sync_service.dart';
import 'package:bookhive_mvp/features/ads/data/ad_repository.dart';
import 'package:bookhive_mvp/features/auth/data/auth_repository.dart';
import 'package:bookhive_mvp/features/community/data/community_repository.dart';
import 'package:bookhive_mvp/features/discovery/data/book_repository.dart';
import 'package:bookhive_mvp/features/library/data/library_repository.dart';
import 'package:bookhive_mvp/features/notifications/data/notification_repository.dart';
import 'package:bookhive_mvp/features/premium/data/package_repository.dart';
import 'package:bookhive_mvp/features/profile/data/profile_repository.dart';
import 'package:bookhive_mvp/features/store/data/exchange_repository.dart';
import 'package:bookhive_mvp/features/store/data/store_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const me = 'a0000000-0000-0000-0000-000000000001';
const nina = 'a0000000-0000-0000-0000-000000000002';
const samir = 'a0000000-0000-0000-0000-000000000003';

typedef Row = Map<String, dynamic>;

Row bookRow(
  String id,
  String title,
  String author, {
  String genre = 'Fiction',
  List<String> tags = const [],
  String isbn = '',
  String description = '',
  int pages = 300,
}) =>
    {
      'id': id,
      'title': title,
      'author': author,
      'genre': genre,
      'tags': tags,
      'isbn': isbn,
      'description': description,
      'pages': pages,
      'language': 'English',
      'created_at': '2026-01-01T10:00:00Z',
    };

Row listingRow(
  String id,
  String bookId, {
  required String seller,
  String type = 'sale',
  int? price = 1000,
}) =>
    {
      'id': id,
      'book_id': bookId,
      'seller_id': seller,
      'description': 'A good copy.',
      'condition': 'Good',
      'book_format': 'Paperback',
      'language': 'English',
      'listing_type': type,
      'status': 'active',
      'price_da': type == 'sale' ? price : null,
      'created_at': '2026-01-01T10:00:00Z',
    };

Row readerRow(
  String id,
  String name, {
  double rating = 0,
  int reviews = 0,
}) =>
    {
      'id': id,
      'full_name': name,
      'username': name.toLowerCase().replaceAll(' ', '.'),
      'city': 'Algiers',
      'seller_rating': rating,
      'seller_review_count': reviews,
      'created_at': '2025-01-01T10:00:00Z',
    };

Row shelfRow(Row book, String status, {int page = 0}) => {
      'user_id': me,
      'book_id': book['id'],
      'status': status,
      'current_page': page,
      'started_at': '2026-01-02T10:00:00Z',
      'updated_at': '2026-01-03T10:00:00Z',
      'books': book,
      'reading_notes': const <Row>[],
    };

class FakeAlarms implements PhoneAlarms {
  final Map<int, ({DateTime at, String text, Map<String, dynamic> data})>
      planned = {};
  bool allowed = true;

  Map<String, DateTime> get times => {
        for (final alarm in planned.values)
          alarm.data['target_book_id'] as String: alarm.at,
      };

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required String text,
    required Map<String, dynamic> data,
  }) async =>
      planned[id] = (at: at, text: text, data: data);

  @override
  Future<void> cancel(int id) async => planned.remove(id);
}

class FakeServer {
  final Map<String, List<Row>> tables;

  final Map<String, Object? Function()> functions = {};

  final List<(String, Object?)> changes = [];

  bool isOffline = false;

  FakeServer(this.tables);

  List<Row> rows(String table) => tables.putIfAbsent(table, () => []);

  static const _keys = {
    'library_entries': ['user_id', 'book_id'],
    'book_deadlines': ['user_id', 'book_id'],
    'reading_goals': ['user_id'],
  };

  Future<http.Response> answer(http.Request request) async {
    if (isOffline) throw http.ClientException('No internet');
    final table = request.url.pathSegments.last;
    final body = request.body.isEmpty ? null : jsonDecode(request.body);
    if (const {'get_ads', 'my_ads'}.contains(table) ||
        functions.containsKey(table)) {
      final function = functions[table];
      return http.Response(
        jsonEncode(function == null
            ? {
                'code': 'PGRST202',
                'message': 'Could not find the function public.$table',
              }
            : function()),
        function == null ? 404 : 200,
        headers: {'content-type': 'application/json; charset=utf-8'},
        request: request,
      );
    }
    var result = rows(table)
        .where((row) => _matches(row, request.url.queryParameters))
        .toList();
    if (request.method != 'GET') {
      changes.add(('${request.method} $table', body));
    }
    switch (request.method) {
      case 'PATCH':
        for (final row in result) {
          row.addAll(body as Row);
        }
      case 'DELETE':
        rows(table).removeWhere(result.contains);
      case 'POST':
        result = [
          for (final row in body is List ? body : [body]) row as Row
        ];
        for (final row in result) {
          final old = rows(table)
              .where((r) =>
                  _keys[table]?.every((key) => r[key] == row[key]) ?? false)
              .firstOrNull;
          if (old != null) {
            old.addAll(row);
          } else {
            rows(table).add({'id': 'new_${rows(table).length}', ...row});
          }
        }
        result = rows(table).reversed.take(1).toList();
    }
    final single = request.headers['Accept']?.contains('pgrst.object') ?? false;
    return http.Response(
      single && result.isEmpty
          ? '{"code":"PGRST116","message":"none","details":"0 rows"}'
          : jsonEncode(single ? result.first : result),
      single && result.isEmpty ? 406 : 200,
      headers: {'content-type': 'application/json; charset=utf-8'},
      request: request,
    );
  }

  static bool _matches(Row row, Map<String, String> query) =>
      query.entries.every((entry) {
        final value = '${row[entry.key]}';
        if (entry.value.startsWith('eq.')) {
          return value == entry.value.substring(3);
        }
        if (entry.value.startsWith('in.(')) {
          return entry.value
              .substring(4, entry.value.length - 1)
              .split(',')
              .map((v) => v.replaceAll('"', ''))
              .contains(value);
        }
        return true;
      });

  Future<SupabaseClient> client({required bool isSignedIn}) async {
    final client = SupabaseClient(
      'http://localhost',
      'key',
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
      httpClient: MockClient(answer),
    );
    if (isSignedIn) await client.auth.setInitialSession(jsonEncode(session()));
    return client;
  }

  static Map<String, dynamic> session() {
    String part(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    final expires = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
    return {
      'access_token':
          '${part({'alg': 'HS256'})}.${part({'sub': me, 'exp': expires})}.x',
      'token_type': 'bearer',
      'expires_in': 3600,
      'refresh_token': 'refresh',
      'user': {
        'id': me,
        'aud': 'authenticated',
        'email': 'lina@example.com',
        'app_metadata': <String, dynamic>{},
        'user_metadata': <String, dynamic>{},
        'created_at': '2026-01-01T10:00:00Z',
      },
    };
  }
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> wait(WidgetTester tester, int seconds) async {
  for (var i = 0; i < seconds; i++) {
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
  }
  await settle(tester);
}

Future<void> startApp(
  WidgetTester tester,
  FakeServer server, {
  String? route,
  String language = 'en',
  bool dark = false,
  FakeAlarms? alarms,
  bool restart = false,
  bool isSignedIn = true,
}) async {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('com.llfbandit.app_links/events'),
    (_) async => null,
  );
  tester.view
    ..physicalSize = const Size(412, 915)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (restart) {
    await tester.pumpWidget(const SizedBox());
  } else {
    SharedPreferences.setMockInitialValues({
      'bookhive_locale_code': language,
      if (dark) 'bookhive_theme_mode': 'dark',
    });
  }
  await tester.runAsync(() async {
    await ServiceLocator.setup();
    final client = await server.client(isSignedIn: isSignedIn);
    await sl.unregister<SupabaseClient>();
    sl.registerSingleton<SupabaseClient>(client);
    await sl.unregister<ReadingReminders>();
    sl.registerSingleton(ReadingReminders(alarms ?? FakeAlarms()));
    await sl.resetLazySingleton<SyncService>();
    await sl.resetLazySingleton<MediaService>();
    await sl.resetLazySingleton<AuthRepository>();
    await sl.resetLazySingleton<BookRepository>();
    await sl.resetLazySingleton<LibraryRepository>();
    await sl.resetLazySingleton<StoreRepository>();
    await sl.resetLazySingleton<CommunityRepository>();
    await sl.resetLazySingleton<NotificationRepository>();
    await sl.resetLazySingleton<ExchangeRepository>();
    await sl.resetLazySingleton<ProfileRepository>();
    await sl.resetLazySingleton<PackageRepository>();
    await sl.resetLazySingleton<AdRepository>();
    if (restart) return;
    DbHelper.instance
      ..pendingMutations.clear()
      ..books.clear()
      ..readers.clear()
      ..listings.clear()
      ..libraryEntries.clear();
  });
  await tester.pumpWidget(BookHiveApp(key: UniqueKey()));
  await settle(tester);
  if (route != null) await openPage(tester, route);
}

Future<void> openPage(WidgetTester tester, String route) async {
  final context = tester.element(find.byType(Scaffold).first);
  GoRouter.of(context).push(route);
  await settle(tester);
}

Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .hitTestable()
        .first,
  );
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder);
  await settle(tester);
}
