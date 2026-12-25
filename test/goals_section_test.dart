import 'dart:convert';

import 'package:bookhive_mvp/core/router/app_routes.dart';
import 'package:bookhive_mvp/features/profile/data/profile_repository.dart';
import 'package:bookhive_mvp/features/profile/logic/goals_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_app.dart';

final _dune = bookRow('dune', 'Dune', 'Frank Herbert');
final _emma = bookRow('emma', 'Emma', 'Jane Austen');
final _circe = bookRow('circe', 'Circe', 'Madeline Miller');

final _now = DateTime.now();
DateTime _inDays(int days) => DateTime(_now.year, _now.month, _now.day + days);
String _sql(DateTime date) => date.toIso8601String().substring(0, 10);

/// Dune is being read, Emma and Circe are saved for later.
FakeServer _server({
  Map<String, DateTime> dates = const {},
  String dune = 'currently_reading',
}) =>
    FakeServer({
      'profiles': [readerRow(me, 'Lina Noui')],
      'public_profiles': [readerRow(me, 'Lina Noui')],
      'books': [_dune, _emma, _circe],
      'library_entries': [
        shelfRow(_dune, dune, page: 40),
        shelfRow(_emma, 'want_to_read'),
        shelfRow(_circe, 'want_to_read'),
      ],
      'book_deadlines': [
        for (final MapEntry(key: book, value: date) in dates.entries)
          {'user_id': me, 'book_id': book, 'finish_by': _sql(date)},
      ],
    });

Map<String, String> _savedDates(FakeServer server) => {
      for (final row in server.rows('book_deadlines'))
        row['book_id'] as String: row['finish_by'] as String,
    };

GoalsState _goals(WidgetTester tester) =>
    tester.element(find.byType(Scaffold).first).read<GoalsCubit>().state;

Future<void> _openGoals(
  WidgetTester tester,
  FakeServer server, {
  FakeAlarms? alarms,
  bool restart = false,
  String language = 'en',
}) async {
  await startApp(
    tester,
    server,
    route: AppRoutes.myGoals,
    alarms: alarms,
    restart: restart,
    language: language,
  );
  await tester.drag(find.byType(ListView).last, const Offset(0, -900));
  await settle(tester);
}

Future<void> _deleteFirst(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
  await settle(tester);
  await tester.tap(find.text('Delete'));
  await settle(tester);
  await tester.tap(find.text('Delete goal'));
  await settle(tester);
}

Future<void> _finishDune(WidgetTester tester) async {
  await openPage(tester, AppRoutes.readingCompanionPath('dune'));
  await tester.enterText(find.byType(TextField).first, '300');
  await scrollAndTap(tester, find.text('Update progress'));
}

/// The account, without the network.
class _Account implements ProfileRepository {
  ReadingGoals? goals;
  bool isOffline = false;

  _Account(Map<String, DateTime> dates) : goals = _with(dates);

  static ReadingGoals _with(Map<String, DateTime> dates) => ReadingGoals(
        yearlyTarget: 12,
        monthlyTarget: 1,
        bookDeadlines: {...dates},
      );

  Map<String, DateTime> get dates => goals!.bookDeadlines;

  void _connect() {
    if (isOffline) throw ClientException('No internet');
  }

  @override
  Future<ReadingGoals?> fetchGoals(String userId) async {
    _connect();
    return _with(dates);
  }

  @override
  Future<void> saveDeadline(String userId, String bookId, DateTime date) async {
    _connect();
    dates[bookId] = date;
  }

  @override
  Future<void> removeDeadline(String userId, String bookId) async {
    _connect();
    dates.remove(bookId);
  }

  @override
  Future<void> saveTargets(
    String userId, {
    required int yearly,
    required int monthly,
  }) async =>
      _connect();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Finish a book by', () {
    testWidgets('should show current reads and dated books to read',
        (tester) async {
      await _openGoals(
        tester,
        _server(dates: {'emma': _inDays(9)}),
      );
      expect(find.text('Dune'), findsWidgets);
      expect(find.text('Emma'), findsWidgets);
      expect(find.text('Circe'), findsNothing);

      // Dune has no date and still has both options.
      await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
      await settle(tester);
      expect(find.byType(PopupMenuItem<String>), findsNWidgets(2));
      expect(find.text('Delete'), findsOneWidget);
      await tester.tap(find.text('Edit'));
      await settle(tester);
      expect(find.text('Edit Goal'), findsOneWidget);
    });

    testWidgets('should keep a deleted current read out after a restart',
        (tester) async {
      final server = _server(dates: {'dune': _inDays(3), 'emma': _inDays(9)});
      final alarms = FakeAlarms();
      await _openGoals(tester, server, alarms: alarms);
      expect(alarms.times.keys, containsAll(['dune', 'emma']));
      await _deleteFirst(tester);

      expect(find.text('Dune'), findsNothing);
      expect(_savedDates(server), {'emma': _sql(_inDays(9))});
      expect(alarms.times.keys, ['emma']);
      // The date at the top is the one of Emma, the only book left.
      final label = DateFormat.yMMMd('en').format(_inDays(9));
      expect(find.text(label), findsNWidgets(2));

      final entry = server.rows('library_entries').first;
      expect(entry['status'], 'currently_reading');
      expect(entry['current_page'], 40);

      await _openGoals(tester, server, restart: true);
      expect(find.text('Emma'), findsWidgets);
      expect(find.text('Dune'), findsNothing);
    });

    testWidgets('should add a book only when a date is saved', (tester) async {
      final server = _server();
      await _openGoals(tester, server);
      await _deleteFirst(tester);
      expect(find.text('No books here yet'), findsOneWidget);

      await scrollAndTap(tester, find.text('Add a book'));
      for (final title in ['Dune', 'Emma', 'Circe']) {
        expect(find.text(title), findsWidgets, reason: title);
      }
      await tester.tap(find.text('Emma').last);
      await settle(tester);
      await scrollAndTap(tester, find.text('Cancel'));
      expect(find.text('No books here yet'), findsOneWidget);

      await scrollAndTap(tester, find.text('Add a book'));
      await tester.tap(find.text('Emma').last);
      await settle(tester);
      await scrollAndTap(tester, find.text('Save Changes'));
      expect(find.text('Emma'), findsWidgets);
      expect(_savedDates(server), {'emma': _sql(_inDays(14))});
      expect(server.rows('library_entries')[1]['status'], 'want_to_read');

      // The current read that was removed can come back the same way.
      await scrollAndTap(tester, find.text('Add a book'));
      await tester.tap(find.text('Dune').last);
      await settle(tester);
      await scrollAndTap(tester, find.text('Save Changes'));
      expect(_goals(tester).removedBooks, isEmpty);
      expect(_savedDates(server).keys, containsAll(['dune', 'emma']));
    });

    testWidgets('should say when there is nothing to add', (tester) async {
      final server = _server();
      server.rows('library_entries').removeRange(1, 3);
      await _openGoals(tester, server);
      await scrollAndTap(tester, find.text('Add a book'));
      expect(find.textContaining('No books to add'), findsOneWidget);
    });

    testWidgets('should be in Arabic too', (tester) async {
      final alarms = FakeAlarms();
      await _openGoals(
        tester,
        _server(dates: {'emma': _inDays(9)}),
        alarms: alarms,
        language: 'ar',
      );
      expect(find.text('إضافة كتاب'), findsOneWidget);
      expect(
        alarms.planned.values.single.text,
        'اليوم هو الموعد الذي خططت فيه لإنهاء Emma.',
      );
    });
  });

  group('A finished or removed book', () {
    testWidgets('should lose its date offline, and in the account later',
        (tester) async {
      final server = _server(dates: {'dune': _inDays(3)});
      final alarms = FakeAlarms();
      await startApp(tester, server, alarms: alarms);
      expect(alarms.times.keys, ['dune']);

      server.isOffline = true;
      await _finishDune(tester);
      expect(_goals(tester).bookDeadlines, isEmpty);
      expect(alarms.planned, isEmpty);
      expect(_savedDates(server), hasLength(1));

      server.isOffline = false;
      await startApp(tester, server, alarms: alarms, restart: true);
      expect(server.rows('library_entries').first['status'], 'completed');
      expect(_savedDates(server), isEmpty);
      expect(_goals(tester).bookDeadlines, isEmpty);
      expect(alarms.planned, isEmpty);
    });

    testWidgets('should lose an old date when the app opens', (tester) async {
      final server = _server(
        dune: 'completed',
        dates: {'dune': _inDays(-30), 'emma': _inDays(2)},
      );
      await startApp(tester, server);
      expect(_savedDates(server).keys, ['emma']);
    });

    testWidgets('should lose its date when it leaves the library',
        (tester) async {
      final server = _server(dates: {'dune': _inDays(3)});
      await startApp(
        tester,
        server,
        route: AppRoutes.readingCompanionPath('dune'),
      );
      await scrollAndTap(tester, find.text('Remove from my library'));
      await tester.tap(find.text('Remove').last);
      await settle(tester);
      expect(server.rows('library_entries'), hasLength(2));
      expect(_savedDates(server), isEmpty);
    });
  });

  testWidgets('A changed date should move the reminder', (tester) async {
    final server = _server(dates: {'dune': _inDays(3)});
    final alarms = FakeAlarms();
    await startApp(tester, server, alarms: alarms);
    final goals = tester.element(find.byType(Scaffold).first);
    await goals.read<GoalsCubit>().setBookDeadline('dune', _inDays(8));
    await settle(tester);
    final day = _inDays(8);
    expect(alarms.times, {'dune': DateTime(day.year, day.month, day.day, 9)});
    expect(_savedDates(server), {'dune': _sql(day)});
  });

  testWidgets('The server should not remind on the day the phone does',
      (tester) async {
    int asked(FakeServer server) => server.changes
        .where((change) => change.$1.endsWith('refresh_reading_reminders'))
        .length;
    final today = _server(dates: {'dune': _inDays(0)});
    await startApp(tester, today);
    expect(asked(today), 0);
    final later = _server(dates: {'dune': _inDays(1)});
    await startApp(tester, later);
    expect(asked(later), 1);
  });

  group('GoalsCubit', () {
    final may = DateTime(2026, 5, 20);
    final june = DateTime(2026, 6, 20);

    Future<GoalsCubit> open(_Account account) async {
      final cubit = GoalsCubit(account);
      await cubit.loadForUser(userId: 'lina');
      return cubit;
    }

    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('should send offline changes without touching other books', () async {
      final account = _Account({'dune': may, 'emma': may});
      var cubit = await open(account);
      account.isOffline = true;
      await cubit.followLibrary(finished: {'dune'});
      await cubit.setBookDeadline('circe', june);
      await cubit.close();

      // Meanwhile another phone changes Emma.
      account.dates['emma'] = june;
      cubit = await open(account);
      expect(cubit.state.bookDeadlines, {'emma': may, 'circe': june});

      account.isOffline = false;
      await cubit.refresh();
      expect(account.dates, {'emma': june, 'circe': june});
      expect(cubit.state.bookDeadlines, account.dates);
    });

    test('should keep removed books per account', () async {
      final cubit = await open(_Account({'dune': may}));
      await cubit.removeBook('dune');
      await cubit.loadForUser(userId: 'nina');
      expect(cubit.state.removedBooks, isEmpty);
      await cubit.loadForUser(userId: 'lina');
      expect(cubit.state.removedBooks, {'dune'});
    });

    test('should show a finished book again when it is read again', () async {
      final cubit = await open(_Account({}));
      await cubit.removeBook('dune');
      await cubit.followLibrary(finished: {'dune'});
      expect(cubit.state.removedBooks, isEmpty);
    });

    test('should read and send the unsaved copy of an older version', () async {
      SharedPreferences.setMockInitialValues({
        'bookhive_local_goals_v1_lina': jsonEncode({
          'yearlyTarget': 24,
          'monthlyTarget': 2,
          'unsaved': true,
          'bookDeadlines': {'dune': may.toIso8601String()},
        }),
      });
      final account = _Account({'emma': may})..isOffline = true;
      final cubit = await open(account);
      expect(cubit.state.yearlyTarget, 24);
      expect(cubit.state.bookDeadlines, {'dune': may});
      account.isOffline = false;
      await cubit.refresh();
      expect(account.dates, {'dune': may});
    });
  });
}
