import 'package:bookhive_mvp/core/router/app_routes.dart';
import 'package:bookhive_mvp/core/services/reading_reminders.dart';
import 'package:bookhive_mvp/features/notifications/logic/notification_target.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_app.dart';

void main() {
  group('ReadingReminders', () {
    final today = DateTime(2026, 5, 10);
    final tomorrow = DateTime(2026, 5, 11);
    late DateTime now;
    late FakeAlarms alarms;
    late ReadingReminders reminders;

    /// Like opening the app again: only the phone's storage is kept.
    void reopen() => reminders = ReadingReminders(alarms, now: () => now);

    Future<void> plan(Map<String, DateTime> days, {String user = 'lina'}) =>
        reminders.plan(user, [
          for (final MapEntry(key: book, value: day) in days.entries)
            (bookId: book, day: day, text: 'Finish $book'),
        ]);

    /// The phone shows what is due.
    void ring() => alarms.planned.removeWhere((_, a) => !a.at.isAfter(now));

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      now = DateTime(2026, 5, 10, 8);
      alarms = FakeAlarms();
      reopen();
    });

    test('should choose 9:00, then 19:00 today, then nothing', () {
      DateTime? time(DateTime day, int hour, [int minute = 0]) =>
          ReadingReminders.timeFor(day, DateTime(2026, 5, 10, hour, minute));
      expect(time(tomorrow, 22), DateTime(2026, 5, 11, 9));
      expect(time(today, 8, 59), DateTime(2026, 5, 10, 9));
      expect(time(today, 9), DateTime(2026, 5, 10, 19));
      expect(time(today, 18, 59), DateTime(2026, 5, 10, 19));
      expect(time(today, 19), isNull);
      expect(time(DateTime(2026, 5, 9), 8), isNull);
    });

    test('should open the book when tapped', () async {
      await plan({'dune': today});
      final alarm = alarms.planned.values.single;
      expect(alarm.text, 'Finish dune');
      expect(pushTarget(alarm.data), AppRoutes.readingCompanionPath('dune'));
    });

    test('should follow a changed date and cancel a deleted one', () async {
      await plan({'dune': today, 'emma': tomorrow});
      await plan({'dune': DateTime(2026, 5, 20), 'emma': tomorrow});
      expect(alarms.times, {
        'dune': DateTime(2026, 5, 20, 9),
        'emma': DateTime(2026, 5, 11, 9),
      });
      await plan({'emma': tomorrow});
      expect(alarms.times.keys, ['emma']);
    });

    test('should not remind again after the one of 9:00', () async {
      await plan({'dune': today});
      now = DateTime(2026, 5, 10, 10);
      ring();
      reopen();
      await plan({'dune': today});
      expect(alarms.planned, isEmpty);

      // Also not by moving the date away and back.
      await plan({'dune': tomorrow});
      await plan({'dune': today});
      expect(alarms.planned, isEmpty);
    });

    test('should leave a late alarm alone, and cancel it with the goal',
        () async {
      await plan({'dune': today});
      now = DateTime(2026, 5, 10, 9, 5);
      reopen();
      await plan({'dune': today});
      expect(alarms.times, {'dune': DateTime(2026, 5, 10, 9)});
      await plan({});
      expect(alarms.planned, isEmpty);
    });

    test('should keep 19:00 for a date set today after 9:00', () async {
      now = DateTime(2026, 5, 10, 11);
      await plan({'dune': today});
      now = DateTime(2026, 5, 10, 15);
      reopen();
      await plan({'dune': today});
      expect(alarms.times, {'dune': DateTime(2026, 5, 10, 19)});
    });

    test('should cancel at logout and plan again at login', () async {
      await plan({'dune': tomorrow});
      await reminders.cancelAll();
      expect(alarms.planned, isEmpty);
      await plan({'dune': tomorrow});
      expect(alarms.times, {'dune': DateTime(2026, 5, 11, 9)});
      await plan({'emma': tomorrow}, user: 'nina');
      expect(alarms.times.keys, ['emma']);
    });

    test('should give one reminder a day with the server', () async {
      await plan({'dune': today, 'emma': tomorrow});
      expect(await reminders.hasOneToday('lina'), isTrue);
      expect(await reminders.hasOneToday('nina'), isFalse);

      // The phone reminds of Dune today, so the server's one is not shown.
      expect(await reminders.claimToday('lina', 'dune'), isFalse);
      // The server was first for Nedjma: no second one from the phone.
      expect(await reminders.claimToday('lina', 'nedjma'), isTrue);
      await plan({'nedjma': today, 'emma': tomorrow});
      expect(alarms.times.keys, ['emma']);
      expect(await reminders.claimToday('lina', 'nedjma'), isFalse);
    });

    test('should leave reminders to the server when alerts are off', () async {
      alarms.allowed = false;
      await plan({'dune': today});
      expect(await reminders.hasOneToday('lina'), isFalse);
    });
  });
}
