import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shows alerts on the phone at a chosen time, also when the app is closed.
abstract interface class PhoneAlarms {
  Future<bool> isAllowed();

  Future<void> schedule({
    required int id,
    required DateTime at,
    required String text,
    required Map<String, dynamic> data,
  });

  Future<void> cancel(int id);
}

typedef BookReminder = ({String bookId, DateTime day, String text});

/// Reminds the reader on the day a book should be finished.
///
/// Remembers which reminders are planned and which were shown, so a book never
/// gets two on the same day.
class ReadingReminders {
  static const _storageKey = 'bookhive_reading_reminders_v1';
  static const _morning = 9;
  static const _evening = 19;

  final PhoneAlarms _alarms;
  final DateTime Function() _now;

  Future<void> _queue = Future.value();
  (String, List<BookReminder>)? _last;

  /// Both are kept by account and book.
  final Map<String, DateTime> _planned = {};
  final Map<String, DateTime> _shown = {};

  ReadingReminders(this._alarms, {DateTime Function() now = DateTime.now})
      : _now = now;

  /// 9:00 on [day]. When that is past, 19:00, but only today.
  static DateTime? timeFor(DateTime day, DateTime now) {
    final morning = DateTime(day.year, day.month, day.day, _morning);
    if (morning.isAfter(now)) return morning;
    final evening = DateTime(day.year, day.month, day.day, _evening);
    return evening.isAfter(now) ? evening : null;
  }

  /// Plans exactly these [reminders] and cancels all the others.
  Future<void> plan(String userId, List<BookReminder> reminders) =>
      _next(() async {
        final last = _last;
        if (last != null &&
            last.$1 == userId &&
            listEquals(last.$2, reminders)) {
          return;
        }
        _last = null;
        final wanted = {
          for (final reminder in reminders)
            _key(userId, reminder.bookId): reminder,
        };
        for (final key in {..._planned.keys, ..._shown.keys}) {
          if (!wanted.containsKey(key)) await _cancel(key);
        }
        for (final MapEntry(:key, value: reminder) in wanted.entries) {
          // This one was shown, or is about to be: Android can be a bit late.
          if (_isSameDay(_shown[key], reminder.day)) {
            if (_planned.containsKey(key)) await _cancel(key);
            continue;
          }
          final planned = _planned[key];
          final at = _isSameDay(planned, reminder.day)
              ? planned
              : timeFor(reminder.day, _now());
          if (at == null) {
            await _cancel(key);
            continue;
          }
          await _alarms.schedule(
            id: _idOf(key),
            at: at,
            text: reminder.text,
            data: {
              'type': 'readingReminder',
              'target_book_id': reminder.bookId,
            },
          );
          _planned[key] = at;
        }
        _last = (userId, reminders);
      });

  /// For when the reader signs out.
  Future<void> cancelAll() => _next(() async {
        _last = null;
        for (final key in {..._planned.keys, ..._shown.keys}) {
          await _cancel(key);
        }
      });

  /// True when the phone reminds the reader of a book today, or already did.
  /// The server must not create reminders then.
  Future<bool> hasOneToday(String userId) async {
    var found = false;
    await _next(() async {
      if (!await _alarms.isAllowed()) return;
      found = [..._planned.entries, ..._shown.entries].any(
        (entry) =>
            entry.key.startsWith('$userId/') && _isSameDay(entry.value, _now()),
      );
    });
    return found;
  }

  /// Whether to show a reminder the server sent. If so, it counts as the one of
  /// today for that book.
  Future<bool> claimToday(String userId, String bookId) async {
    var free = true;
    await _next(() async {
      final key = _key(userId, bookId);
      free = !_isSameDay(_shown[key], _now()) &&
          !_isSameDay(_planned[key], _now());
      if (free) _shown[key] = _now();
    });
    return free;
  }

  /// Runs one change at a time on the saved plan. A failure is not fatal: the
  /// next change tries again.
  Future<void> _next(Future<void> Function() change) =>
      _queue = _queue.then((_) async {
        try {
          final prefs = await SharedPreferences.getInstance();
          _read(prefs.getString(_storageKey));
          try {
            await change();
          } finally {
            await prefs.setString(_storageKey, _write());
          }
        } catch (error) {
          debugPrint('Reading reminders were not updated: $error');
        }
      });

  void _read(String? raw) {
    final saved = raw == null ? const {} : jsonDecode(raw) as Map;
    Map<String, DateTime> dates(String name) => {
          for (final entry in (saved[name] as Map? ?? const {}).entries)
            entry.key as String: DateTime.parse(entry.value as String),
        };
    _planned
      ..clear()
      ..addAll(dates('planned'));
    final due = {
      for (final entry in _planned.entries)
        if (!entry.value.isAfter(_now())) entry.key: entry.value,
    };
    _planned.removeWhere((key, _) => due.containsKey(key));
    _shown
      ..clear()
      ..addAll(dates('shown'))
      ..addAll(due)
      ..removeWhere((_, at) => !_isSameDay(at, _now()));
  }

  String _write() {
    Map<String, String> texts(Map<String, DateTime> dates) =>
        dates.map((key, at) => MapEntry(key, at.toIso8601String()));
    return jsonEncode({'planned': texts(_planned), 'shown': texts(_shown)});
  }

  Future<void> _cancel(String key) async {
    await _alarms.cancel(_idOf(key));
    _planned.remove(key);
  }

  static String _key(String userId, String bookId) => '$userId/$bookId';

  /// The same number every time, within the 32 bits Android accepts.
  static int _idOf(String key) =>
      key.codeUnits.fold(7, (hash, unit) => (hash * 31 + unit) & 0x7fffffff);

  static bool _isSameDay(DateTime? a, DateTime b) =>
      a != null && a.year == b.year && a.month == b.month && a.day == b.day;
}
