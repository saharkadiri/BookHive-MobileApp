import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../../../core/models/library_entry_model.dart';
import '../../library/logic/library_bloc.dart';
import '../data/profile_repository.dart';

class GoalsState extends Equatable {
  /// The account these goals belong to, once they are read from the device.
  final String? userId;
  final int yearlyTarget;
  final int monthlyTarget;
  final int selectedYear;
  final int selectedMonth;
  final Map<String, DateTime> bookDeadlines;

  /// Books the reader took out of "Finish a book by...". Kept on the device.
  final Set<String> removedBooks;

  const GoalsState({
    this.userId,
    this.yearlyTarget = 0,
    this.monthlyTarget = 0,
    required this.selectedYear,
    required this.selectedMonth,
    this.bookDeadlines = const {},
    this.removedBooks = const {},
  });

  factory GoalsState.initial({String? userId}) {
    final now = DateTime.now();
    return GoalsState(
      userId: userId,
      selectedYear: now.year,
      selectedMonth: now.month,
    );
  }

  DateTime? deadlineFor(String bookId) => bookDeadlines[bookId];

  /// The books in "Finish a book by...": the current reads, then the books to
  /// read that have a date.
  List<LibraryEntryModel> booksToFinish(LibraryState library) => [
        ...library.activeReading.where(_shows),
        ...library.wantToRead.where(_shows),
      ];

  /// The books that can be added to that section.
  List<LibraryEntryModel> booksToAdd(LibraryState library) => [
        ...library.wantToRead.where((entry) => !_shows(entry)),
        ...library.activeReading.where((entry) => !_shows(entry)),
      ];

  bool _shows(LibraryEntryModel entry) =>
      !removedBooks.contains(entry.book.id) &&
      (entry.status == ReadingStatus.reading ||
          bookDeadlines.containsKey(entry.book.id));

  /// The nearest finish date from [today] on among [bookIds], if any.
  DateTime? nextDeadline(Iterable<String> bookIds, DateTime today) {
    final start = DateTime(today.year, today.month, today.day);
    DateTime? next;
    for (final date in bookIds.map(deadlineFor).nonNulls) {
      if (date.isBefore(start)) continue;
      if (next == null || date.isBefore(next)) next = date;
    }
    return next;
  }

  GoalsState copyWith({
    int? yearlyTarget,
    int? monthlyTarget,
    int? selectedYear,
    int? selectedMonth,
    Map<String, DateTime>? bookDeadlines,
    Set<String>? removedBooks,
  }) {
    return GoalsState(
      userId: userId,
      yearlyTarget: yearlyTarget ?? this.yearlyTarget,
      monthlyTarget: monthlyTarget ?? this.monthlyTarget,
      selectedYear: selectedYear ?? this.selectedYear,
      selectedMonth: selectedMonth ?? this.selectedMonth,
      bookDeadlines: bookDeadlines ?? this.bookDeadlines,
      removedBooks: removedBooks ?? this.removedBooks,
    );
  }

  @override
  List<Object?> get props => [
        userId,
        yearlyTarget,
        monthlyTarget,
        selectedYear,
        selectedMonth,
        bookDeadlines,
        removedBooks,
      ];
}

/// Keeps goals on the device, so they open offline, and in the account.
class GoalsCubit extends Cubit<GoalsState> {
  static const _storagePrefix = 'bookhive_local_goals_v1';

  final ProfileRepository? _repository;
  String? _userId;

  /// Changes that still have to reach the account.
  Set<String> _pendingBooks = {};
  bool _pendingTargets = false;

  /// The copy on the device comes from a version that did not keep track of
  /// single changes.
  bool _oldCopy = false;
  bool _oldCopyUnsaved = false;

  Set<String> _finishedBooks = const {};
  int _changes = 0;
  Future<void>? _uploading;

  GoalsCubit([this._repository]) : super(GoalsState.initial());

  String get _storageKey {
    final userId = _userId;
    return userId == null ? _storagePrefix : '${_storagePrefix}_$userId';
  }

  bool get _hasAccount => _repository != null && _userId != null;

  bool get _hasPending => _pendingTargets || _pendingBooks.isNotEmpty;

  /// True once the goals of the current account are read from the device.
  bool get _isRead => state.userId == _userId;

  Future<void> loadForUser({String? userId}) async {
    final id = _userId = (userId?.isEmpty ?? true) ? null : userId;
    _pendingBooks = {};
    _pendingTargets = false;
    _oldCopy = false;
    _finishedBooks = const {};
    final prefs = await SharedPreferences.getInstance();
    if (isClosed || _userId != id) return;
    _readLocal(prefs.getString(_storageKey));
    await _forget(_finishedBooks);
    await refresh();
  }

  /// Sends the changes made offline, then reads the account again.
  Future<void> refresh() async {
    final repository = _repository;
    final userId = _userId;
    if (repository == null || userId == null || !_isRead) return;
    try {
      if (_oldCopy) await _queueOldCopy(repository, userId);
      await _upload();
      if (_userId != userId || _hasPending) return;

      final changes = _changes;
      final saved = await repository.fetchGoals(userId);
      // A change made while waiting is newer than this answer.
      if (isClosed || _userId != userId || _changes != changes) return;
      emit(state.copyWith(
        yearlyTarget: saved?.yearlyTarget ?? 0,
        monthlyTarget: saved?.monthlyTarget ?? 0,
        bookDeadlines: saved?.bookDeadlines ?? const {},
      ));
      await _writeLocal();
      await _forget(_finishedBooks);
    } catch (error) {
      debugPrint('Goals were not refreshed: $error');
    }
  }

  void _readLocal(String? raw) {
    final empty = GoalsState.initial(userId: _userId);
    if (raw == null || raw.isEmpty) return emit(empty);
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _oldCopy = !map.containsKey('pendingBooks');
      _oldCopyUnsaved = map['unsaved'] as bool? ?? false;
      _pendingBooks = {...?(map['pendingBooks'] as List?)?.cast<String>()};
      _pendingTargets = map['pendingTargets'] as bool? ?? false;
      emit(empty.copyWith(
        yearlyTarget: (map['yearlyTarget'] as num?)?.toInt(),
        monthlyTarget: (map['monthlyTarget'] as num?)?.toInt(),
        bookDeadlines: {
          for (final entry in (map['bookDeadlines'] as Map? ?? {}).entries)
            if (DateTime.tryParse('${entry.value}') case final date?)
              '${entry.key}': date,
        },
        removedBooks: {...?(map['removedBooks'] as List?)?.cast<String>()},
      ));
    } catch (_) {
      emit(empty);
    }
  }

  Future<void> setYearlyTarget(int target) => _change(
        state.copyWith(yearlyTarget: target < 0 ? 0 : target),
        targets: true,
      );

  Future<void> setMonthlyTarget(int target) => _change(
        state.copyWith(monthlyTarget: target < 0 ? 0 : target),
        targets: true,
      );

  void setSelectedYear(int year) => emit(state.copyWith(selectedYear: year));

  void setSelectedMonth(int month) =>
      emit(state.copyWith(selectedMonth: month.clamp(1, 12)));

  /// Also puts the book in the section when it was not there.
  Future<void> setBookDeadline(String bookId, DateTime date) => _change(
        state.copyWith(
          bookDeadlines: {
            ...state.bookDeadlines,
            bookId: DateTime(date.year, date.month, date.day),
          },
          removedBooks: {...state.removedBooks}..remove(bookId),
        ),
        books: {bookId},
      );

  /// Takes the book out of the section and deletes its date.
  Future<void> removeBook(String bookId) => _change(
        state.copyWith(
          bookDeadlines: {...state.bookDeadlines}..remove(bookId),
          removedBooks: {...state.removedBooks, bookId},
        ),
        books: {bookId},
      );

  /// Follows the library: a [finished] book needs no goal any more, and a book
  /// that was just added or removed starts without one.
  Future<void> followLibrary({
    required Set<String> finished,
    Set<String> addedOrRemoved = const {},
  }) async {
    _finishedBooks = finished;
    await _forget({...finished, ...addedOrRemoved});
  }

  Future<void> _forget(Set<String> bookIds) async {
    if (!_isRead) return;
    final dated = bookIds.where(state.bookDeadlines.containsKey).toSet();
    if (dated.isEmpty && !bookIds.any(state.removedBooks.contains)) return;
    await _change(
      state.copyWith(
        bookDeadlines: {
          for (final MapEntry(:key, :value) in state.bookDeadlines.entries)
            if (!dated.contains(key)) key: value,
        },
        removedBooks: state.removedBooks.difference(bookIds),
      ),
      books: dated,
    );
  }

  /// Saves on the device first, so nothing waits for the network.
  Future<void> _change(
    GoalsState next, {
    Set<String> books = const {},
    bool targets = false,
  }) async {
    if (!_isRead) return;
    emit(next);
    _changes++;
    if (_hasAccount) {
      _pendingBooks.addAll(books);
      _pendingTargets = _pendingTargets || targets;
    }
    await _writeLocal();
    if (_hasAccount) unawaited(_upload());
  }

  /// Two uploads at once could arrive in the wrong order, so callers share one.
  Future<void> _upload() =>
      _uploading ??= _uploadPending().whenComplete(() => _uploading = null);

  Future<void> _uploadPending() async {
    final repository = _repository!;
    while (!isClosed && _hasPending) {
      final userId = _userId;
      if (userId == null) return;
      final sendsTargets = _pendingTargets;
      final (yearly, monthly) = (state.yearlyTarget, state.monthlyTarget);
      final bookId = sendsTargets ? null : _pendingBooks.first;
      final date = bookId == null ? null : state.deadlineFor(bookId);
      try {
        if (bookId == null) {
          await repository.saveTargets(
            userId,
            yearly: yearly,
            monthly: monthly,
          );
        } else if (date == null) {
          await repository.removeDeadline(userId, bookId);
        } else {
          await repository.saveDeadline(userId, bookId, date);
        }
      } on PostgrestException catch (error) {
        // Trying again would be refused again, and hold up the other changes.
        debugPrint('Dropped a goal the server refused: $error');
      } catch (error) {
        debugPrint('Goals will be saved to the account later: $error');
        return;
      }
      if (_userId != userId) continue;
      // What changed while it was being sent has to be sent again.
      if (bookId == null) {
        _pendingTargets =
            (yearly, monthly) != (state.yearlyTarget, state.monthlyTarget);
      } else if (state.deadlineFor(bookId) == date) {
        _pendingBooks.remove(bookId);
      }
      await _writeLocal();
    }
  }

  /// Older versions replaced everything in the account with an unsaved copy.
  Future<void> _queueOldCopy(
    ProfileRepository repository,
    String userId,
  ) async {
    final saved = await repository.fetchGoals(userId);
    if (_userId != userId) return;
    if (_oldCopyUnsaved || saved == null) {
      _pendingTargets = true;
      _pendingBooks.addAll([
        ...state.bookDeadlines.keys,
        ...?saved?.bookDeadlines.keys,
      ]);
    }
    _oldCopy = false;
    await _writeLocal();
  }

  Future<void> _writeLocal() async {
    final key = _storageKey;
    final copy = jsonEncode({
      'yearlyTarget': state.yearlyTarget,
      'monthlyTarget': state.monthlyTarget,
      'bookDeadlines': {
        for (final entry in state.bookDeadlines.entries)
          entry.key: entry.value.toIso8601String(),
      },
      'removedBooks': [...state.removedBooks],
      if (_oldCopy)
        'unsaved': _oldCopyUnsaved
      else ...{
        'pendingBooks': [..._pendingBooks],
        'pendingTargets': _pendingTargets,
      },
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, copy);
  }
}
