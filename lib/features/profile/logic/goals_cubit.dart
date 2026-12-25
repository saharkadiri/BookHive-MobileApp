import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/profile_repository.dart';

class GoalsState extends Equatable {
  final int yearlyTarget;
  final int monthlyTarget;
  final int selectedYear;
  final int selectedMonth;
  final Map<String, DateTime> bookDeadlines;

  const GoalsState({
    this.yearlyTarget = 0,
    this.monthlyTarget = 0,
    required this.selectedYear,
    required this.selectedMonth,
    this.bookDeadlines = const {},
  });

  factory GoalsState.initial() {
    final now = DateTime.now();
    return GoalsState(
      selectedYear: now.year,
      selectedMonth: now.month,
    );
  }

  DateTime? deadlineFor(String bookId) => bookDeadlines[bookId];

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
  }) {
    return GoalsState(
      yearlyTarget: yearlyTarget ?? this.yearlyTarget,
      monthlyTarget: monthlyTarget ?? this.monthlyTarget,
      selectedYear: selectedYear ?? this.selectedYear,
      selectedMonth: selectedMonth ?? this.selectedMonth,
      bookDeadlines: bookDeadlines ?? this.bookDeadlines,
    );
  }

  @override
  List<Object?> get props => [
        yearlyTarget,
        monthlyTarget,
        selectedYear,
        selectedMonth,
        bookDeadlines,
      ];
}

/// Keeps goals on the device, so they open offline, and in the account.
class GoalsCubit extends Cubit<GoalsState> {
  static const _storagePrefix = 'bookhive_local_goals_v1';

  final ProfileRepository? _repository;
  String? _userId;
  bool _unsaved = false;

  GoalsCubit([this._repository]) : super(GoalsState.initial());

  String get _storageKey {
    final userId = _userId;
    return userId == null ? _storagePrefix : '${_storagePrefix}_$userId';
  }

  Future<void> loadForUser({String? userId}) async {
    _userId = (userId?.isEmpty ?? true) ? null : userId;
    _unsaved = false;
    final prefs = await SharedPreferences.getInstance();
    final hasLocalCopy = _readLocal(prefs.getString(_storageKey));
    final repository = _repository;
    if (repository == null || _userId == null) return;

    try {
      final saved = await repository.fetchGoals(_userId!);
      if (isClosed || _userId != userId) return;
      if (saved == null || _unsaved) {
        if (hasLocalCopy) await _uploadAll(saved);
        return;
      }
      emit(state.copyWith(
        yearlyTarget: saved.yearlyTarget,
        monthlyTarget: saved.monthlyTarget,
        bookDeadlines: saved.bookDeadlines,
      ));
      await _writeLocal();
    } catch (error) {
      debugPrint('Goals were not refreshed: $error');
    }
  }

  bool _readLocal(String? raw) {
    if (raw == null || raw.isEmpty) {
      emit(GoalsState.initial());
      return false;
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _unsaved = map['unsaved'] as bool? ?? false;
      emit(GoalsState.initial().copyWith(
        yearlyTarget: (map['yearlyTarget'] as num?)?.toInt(),
        monthlyTarget: (map['monthlyTarget'] as num?)?.toInt(),
        bookDeadlines: {
          for (final entry in (map['bookDeadlines'] as Map? ?? {}).entries)
            if (DateTime.tryParse('${entry.value}') case final date?)
              '${entry.key}': date,
        },
      ));
      return true;
    } catch (_) {
      emit(GoalsState.initial());
      return false;
    }
  }

  Future<void> setYearlyTarget(int target) => _save(
        state.copyWith(yearlyTarget: target < 0 ? 0 : target),
        _uploadTargets,
      );

  Future<void> setMonthlyTarget(int target) => _save(
        state.copyWith(monthlyTarget: target < 0 ? 0 : target),
        _uploadTargets,
      );

  void setSelectedYear(int year) => emit(state.copyWith(selectedYear: year));

  void setSelectedMonth(int month) =>
      emit(state.copyWith(selectedMonth: month.clamp(1, 12)));

  Future<void> setBookDeadline(String bookId, DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return _save(
      state.copyWith(bookDeadlines: {...state.bookDeadlines, bookId: day}),
      (repository, userId) => repository.saveDeadline(userId, bookId, day),
    );
  }

  Future<void> removeBookDeadline(String bookId) async {
    if (!state.bookDeadlines.containsKey(bookId)) return;
    await _save(
      state.copyWith(
        bookDeadlines: {...state.bookDeadlines}..remove(bookId),
      ),
      (repository, userId) => repository.removeDeadline(userId, bookId),
    );
  }

  Future<void> _uploadTargets(ProfileRepository repository, String userId) =>
      repository.saveTargets(
        userId,
        yearly: state.yearlyTarget,
        monthly: state.monthlyTarget,
      );

  Future<void> _save(
    GoalsState next,
    Future<void> Function(ProfileRepository repository, String userId) upload,
  ) async {
    emit(next);
    final repository = _repository;
    final userId = _userId;
    if (repository != null && userId != null) {
      try {
        await upload(repository, userId);
      } catch (error) {
        _unsaved = true;
        debugPrint('Goals will be saved to the account later: $error');
      }
    }
    await _writeLocal();
  }

  Future<void> _uploadAll(ReadingGoals? saved) async {
    final repository = _repository!;
    final userId = _userId!;
    await _uploadTargets(repository, userId);
    for (final entry in state.bookDeadlines.entries) {
      await repository.saveDeadline(userId, entry.key, entry.value);
    }
    for (final bookId in saved?.bookDeadlines.keys ?? const <String>[]) {
      if (!state.bookDeadlines.containsKey(bookId)) {
        await repository.removeDeadline(userId, bookId);
      }
    }
    _unsaved = false;
    await _writeLocal();
  }

  Future<void> _writeLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'yearlyTarget': state.yearlyTarget,
        'monthlyTarget': state.monthlyTarget,
        'unsaved': _unsaved,
        'bookDeadlines': {
          for (final entry in state.bookDeadlines.entries)
            entry.key: entry.value.toIso8601String(),
        },
      }),
    );
  }
}
