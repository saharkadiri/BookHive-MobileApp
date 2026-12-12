import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// Client-side state for reading goals (no backend persistence yet).
class GoalsCubit extends Cubit<GoalsState> {
  static const _storagePrefix = 'bookhive_local_goals_v1';
  String _activeKey = _storagePrefix;

  GoalsCubit() : super(GoalsState.initial());

  Future<void> loadForUser({
    String? userId,
    int initialYearly = 0,
    int initialMonthly = 0,
  }) async {
    _activeKey = userId == null || userId.isEmpty
        ? _storagePrefix
        : '${_storagePrefix}_$userId';
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_activeKey);
    final now = DateTime.now();
    if (raw == null || raw.isEmpty) {
      emit(GoalsState(
        yearlyTarget: initialYearly,
        monthlyTarget: initialMonthly,
        selectedYear: now.year,
        selectedMonth: now.month,
      ));
      return;
    }

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final rawDeadlines =
          map['bookDeadlines'] as Map<String, dynamic>? ?? const {};
      final deadlines = <String, DateTime>{};
      for (final entry in rawDeadlines.entries) {
        final parsed = DateTime.tryParse(entry.value.toString());
        if (parsed != null) deadlines[entry.key] = parsed;
      }
      emit(GoalsState(
        yearlyTarget:
            (map['yearlyTarget'] as num?)?.toInt() ?? initialYearly,
        monthlyTarget:
            (map['monthlyTarget'] as num?)?.toInt() ?? initialMonthly,
        selectedYear: (map['selectedYear'] as num?)?.toInt() ?? now.year,
        selectedMonth:
            ((map['selectedMonth'] as num?)?.toInt() ?? now.month).clamp(1, 12),
        bookDeadlines: deadlines,
      ));
    } catch (_) {
      emit(GoalsState(
        yearlyTarget: initialYearly,
        monthlyTarget: initialMonthly,
        selectedYear: now.year,
        selectedMonth: now.month,
      ));
    }
  }

  Future<void> setYearlyTarget(int target) async {
    final next = target < 0 ? 0 : target;
    emit(state.copyWith(yearlyTarget: next));
    await _persist();
  }

  Future<void> setMonthlyTarget(int target) async {
    final next = target < 0 ? 0 : target;
    emit(state.copyWith(monthlyTarget: next));
    await _persist();
  }

  Future<void> setSelectedYear(int year) async {
    emit(state.copyWith(selectedYear: year));
    await _persist();
  }

  Future<void> setSelectedMonth(int month) async {
    emit(state.copyWith(selectedMonth: month.clamp(1, 12)));
    await _persist();
  }

  Future<void> setBookDeadline(String bookId, DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    final updated = Map<String, DateTime>.from(state.bookDeadlines)
      ..[bookId] = normalized;
    emit(state.copyWith(bookDeadlines: updated));
    await _persist();
  }

  Future<void> removeBookDeadline(String bookId) async {
    if (!state.bookDeadlines.containsKey(bookId)) return;
    final updated = Map<String, DateTime>.from(state.bookDeadlines)
      ..remove(bookId);
    emit(state.copyWith(bookDeadlines: updated));
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode({
      'yearlyTarget': state.yearlyTarget,
      'monthlyTarget': state.monthlyTarget,
      'selectedYear': state.selectedYear,
      'selectedMonth': state.selectedMonth,
      'bookDeadlines': {
        for (final entry in state.bookDeadlines.entries)
          entry.key: entry.value.toIso8601String(),
      },
    });
    await prefs.setString(_activeKey, payload);
  }
}
