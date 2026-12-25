import 'package:bookhive_mvp/core/router/app_routes.dart';
import 'package:bookhive_mvp/features/profile/logic/goals_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'support/fake_app.dart';

final _dune = bookRow('dune', 'Dune', 'Frank Herbert');
final _emma = bookRow('emma', 'Emma', 'Jane Austen');

FakeServer _server({
  String status = 'currently_reading',
  Map<String, DateTime> deadlines = const {},
}) =>
    FakeServer({
      'profiles': [readerRow(me, 'Lina Noui')],
      'public_profiles': [readerRow(me, 'Lina Noui')],
      'books': [_dune, _emma],
      'library_entries': [
        shelfRow(_dune, status, page: 40),
        shelfRow(_emma, 'currently_reading', page: 10),
      ],
      'book_deadlines': [
        for (final MapEntry(key: book, value: date) in deadlines.entries)
          {
            'user_id': me,
            'book_id': book,
            'finish_by': date.toIso8601String().substring(0, 10),
          },
      ],
    });

void main() {
  final now = DateTime.now();
  DateTime inDays(int days) => DateTime(now.year, now.month, now.day + days);
  String label(DateTime date) => DateFormat.yMMMd('en').format(date);

  group('GoalsState', () {
    final today = DateTime(2026, 5, 10, 18);
    final state = GoalsState.initial().copyWith(
      bookDeadlines: {
        'late': DateTime(2026, 5, 9),
        'today': DateTime(2026, 5, 10),
        'soon': DateTime(2026, 5, 12),
        'later': DateTime(2026, 6),
      },
    );

    test('should give the nearest date that is not past', () {
      expect(
        state.nextDeadline(['later', 'late', 'soon'], today),
        DateTime(2026, 5, 12),
      );
      expect(
        state.nextDeadline(['soon', 'today'], today),
        DateTime(2026, 5, 10),
      );
    });

    test('should give nothing without an upcoming date', () {
      expect(state.nextDeadline(['late', 'unknown'], today), isNull);
      expect(state.nextDeadline([], today), isNull);
    });
  });

  testWidgets('My Goals should show the nearest finish date in its title row',
      (tester) async {
    await startApp(
      tester,
      _server(deadlines: {'dune': inDays(20), 'emma': inDays(5)}),
      route: AppRoutes.myGoals,
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await settle(tester);

    final title = find.text('Finish a book by...');
    expect(
      tester.getCenter(find.text(label(inDays(5))).first).dy,
      closeTo(tester.getCenter(title).dy, 12),
    );
    // Each card keeps its own date.
    expect(find.text(label(inDays(5))), findsNWidgets(2));
    expect(find.textContaining('Today'), findsNothing);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Delete'), findsNothing);

    await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
    await settle(tester);
    expect(find.text('Edit deadline'), findsOneWidget);
    expect(find.text('Delete goal'), findsOneWidget);
  });

  testWidgets('My Goals should show no date when no book has one',
      (tester) async {
    await startApp(tester, _server(), route: AppRoutes.myGoals);
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await settle(tester);
    expect(find.text('Finish a book by...'), findsOneWidget);
    expect(find.textContaining('${now.day}, ${now.year}'), findsNothing);
  });

  group('Reading page', () {
    Future<void> setPage(WidgetTester tester, String page) async {
      await tester.enterText(find.byType(TextField).first, page);
      await scrollAndTap(tester, find.text('Update progress'));
    }

    testWidgets('should not offer to pause, abandon, resume or finish',
        (tester) async {
      for (final status in ['currently_reading', 'paused']) {
        await startApp(
          tester,
          _server(status: status),
          route: AppRoutes.readingCompanionPath('dune'),
        );
        expect(find.text('Update progress'), findsOneWidget);
        for (final label in [
          'Pause',
          'Abandon',
          'Resume reading',
          'Mark as finished',
        ]) {
          expect(find.text(label), findsNothing, reason: label);
        }
      }
    });

    for (final status in ['paused', 'abandoned']) {
      for (final page in ['55', '40']) {
        testWidgets(
            'should make a book that is $status active again at page $page',
            (tester) async {
          final server = _server(status: status);
          await startApp(
            tester,
            server,
            route: AppRoutes.readingCompanionPath('dune'),
          );
          await setPage(tester, page);
          final row = server.rows('library_entries').first;
          expect(row['status'], 'currently_reading');
          expect(row['current_page'], int.parse(page));
        });
      }
    }

    testWidgets('should finish the book and ask for a rating at the last page',
        (tester) async {
      final server = _server();
      await startApp(
        tester,
        server,
        route: AppRoutes.readingCompanionPath('dune'),
      );
      await setPage(tester, '300');
      expect(server.rows('library_entries').first['status'], 'completed');
      expect(find.text('You finished it!'), findsOneWidget);
    });
  });
}
