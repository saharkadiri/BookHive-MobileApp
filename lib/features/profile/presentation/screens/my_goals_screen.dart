import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/localization/reading_status_localization.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../library/logic/library_bloc.dart';
import '../../logic/goals_cubit.dart';
import '../../../../l10n/app_localizations.dart';

class MyGoalsScreen extends StatelessWidget {
  const MyGoalsScreen({super.key});

  List<String> _months(BuildContext context) => [
        for (var month = 1; month <= 12; month++)
          DateFormat.MMM(Localizations.localeOf(context).languageCode)
              .format(DateTime(2026, month)),
      ];

  int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  Future<void> _confirmDelete(
    BuildContext context,
    LibraryEntryModel entry,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await MyConfirmationDialog.show(
      context,
      title: l10n.deleteGoalQuestion,
      message: l10n.deleteGoalWarning,
      highlightText: l10n.finishingGoalOf(entry.book.title),
      confirmLabel: l10n.deleteGoal,
    );
    if (!confirmed || !context.mounted) return;
    await context.read<GoalsCubit>().removeBook(entry.book.id);
    if (context.mounted) {
      MySnackBar.showInfo(context, l10n.goalDeleted(entry.book.title));
    }
  }

  /// The date page adds the book, once a date is saved.
  Future<void> _addBook(
    BuildContext context,
    List<LibraryEntryModel> books,
  ) async {
    final bookId = await showHiveSheet<String>(
      context,
      builder: (_) => _GoalBookPicker(books: books),
    );
    if (bookId == null || !context.mounted) return;
    context.push(AppRoutes.editGoalPath(bookId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final months = _months(context);
    final libState = context.watch<LibraryBloc>().state;
    final goalsState = context.watch<GoalsCubit>().state;

    final now = DateTime.now();
    final yearlyTarget = goalsState.yearlyTarget;
    final monthlyTarget = goalsState.monthlyTarget;

    final finishedInYear = libState.finishedIn(goalsState.selectedYear);
    final finishedInMonth = libState.finishedIn(
      goalsState.selectedYear,
      goalsState.selectedMonth,
    );

    final yearOptions = [now.year - 1, now.year, now.year + 1];
    final booksToFinish = goalsState.booksToFinish(libState);
    final nextDeadline = goalsState.nextDeadline(
      booksToFinish.map((entry) => entry.book.id),
      now,
    );
    final lastMonthDay =
        _daysInMonth(goalsState.selectedYear, goalsState.selectedMonth);
    final selectedMonthName = months[goalsState.selectedMonth - 1];

    return Scaffold(
      appBar: HiveAppBar(showBack: true, title: l10n.myGoals),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            l10n.goalsHeadline,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontFamily: AppFonts.rounded,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.goalsSubtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          _GoalTargetCard(
            title: l10n.goalsThisYear,
            periodLabel: '${goalsState.selectedYear}',
            periodChoices: yearOptions
                .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                .toList(),
            selectedPeriod: goalsState.selectedYear,
            onPeriodChanged: (y) {
              if (y != null) context.read<GoalsCubit>().setSelectedYear(y);
            },
            target: yearlyTarget,
            completed: finishedInYear,
            onDecrement: () =>
                context.read<GoalsCubit>().setYearlyTarget(yearlyTarget - 1),
            onIncrement: () =>
                context.read<GoalsCubit>().setYearlyTarget(yearlyTarget + 1),
            footerText: yearlyTarget == 0
                ? l10n.goalsSetYearly
                : finishedInYear >= yearlyTarget
                    ? l10n.goalsYearReached(goalsState.selectedYear)
                    : l10n.goalsYearRemaining(
                        yearlyTarget - finishedInYear, goalsState.selectedYear),
          ),
          const SizedBox(height: 14),
          _GoalTargetCard(
            title: l10n.goalsThisMonth,
            periodLabel: '$selectedMonthName ${goalsState.selectedYear}',
            periodChoices: List.generate(
              12,
              (idx) => DropdownMenuItem(
                value: idx + 1,
                child: Text(
                  '${months[idx]} ${goalsState.selectedYear}',
                ),
              ),
            ),
            selectedPeriod: goalsState.selectedMonth,
            onPeriodChanged: (m) {
              if (m != null) context.read<GoalsCubit>().setSelectedMonth(m);
            },
            target: monthlyTarget,
            completed: finishedInMonth,
            onDecrement: () =>
                context.read<GoalsCubit>().setMonthlyTarget(monthlyTarget - 1),
            onIncrement: () =>
                context.read<GoalsCubit>().setMonthlyTarget(monthlyTarget + 1),
            footerText: monthlyTarget == 0
                ? l10n.goalsSetMonthly
                : finishedInMonth >= monthlyTarget
                    ? l10n.goalsMonthReached(selectedMonthName)
                    : l10n.goalsMonthRemaining(
                        monthlyTarget - finishedInMonth,
                        lastMonthDay,
                        selectedMonthName,
                        goalsState.selectedYear),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.goalsFinishBy,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (nextDeadline != null) ...[
                const SizedBox(width: 8),
                Text(
                  fullDate(context, nextDeadline),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.goalsFinishLine,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (booksToFinish.isEmpty)
            HiveCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.goalsNoCurrentBooks,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.goalsMarkReading,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  HiveButton(
                    label: l10n.goalsOpenLibrary,
                    variant: HiveButtonVariant.outlined,
                    height: 40,
                    borderRadius: 10,
                    onPressed: () => context.push(AppRoutes.myLibrary),
                  ),
                ],
              ),
            )
          else
            ...booksToFinish.map((entry) {
              final deadline = goalsState.deadlineFor(entry.book.id);
              return Padding(
                key: ValueKey(entry.book.id),
                padding: const EdgeInsets.only(bottom: 12),
                child: _BookDeadlineGoalCard(
                  entry: entry,
                  deadline: deadline,
                  formattedDate:
                      deadline == null ? null : fullDate(context, deadline),
                  onEditTap: () =>
                      context.push(AppRoutes.editGoalPath(entry.book.id)),
                  onDeleteTap: () => _confirmDelete(context, entry),
                ),
              );
            }),
          if (booksToFinish.isEmpty) const SizedBox(height: 12),
          HiveButton(
            label: l10n.addGoalBook,
            leadingIcon: Icons.add_rounded,
            variant: HiveButtonVariant.outlined,
            height: 46,
            borderRadius: 12,
            onPressed: () => _addBook(context, goalsState.booksToAdd(libState)),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              l10n.goalsSavedNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalTargetCard extends StatelessWidget {
  final String title;
  final String periodLabel;
  final List<DropdownMenuItem<int>> periodChoices;
  final int selectedPeriod;
  final ValueChanged<int?> onPeriodChanged;
  final int target;
  final int completed;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final String footerText;

  const _GoalTargetCard({
    required this.title,
    required this.periodLabel,
    required this.periodChoices,
    required this.selectedPeriod,
    required this.onPeriodChanged,
    required this.target,
    required this.completed,
    required this.onDecrement,
    required this.onIncrement,
    required this.footerText,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final progress = target <= 0 ? 0.0 : (completed / target).clamp(0.0, 1.0);
    final pillBg =
        context.isDark ? const Color(0xFF2B2314) : const Color(0xFFF6E7BD);

    return HiveCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: selectedPeriod,
                    isDense: true,
                    icon:
                        const Icon(Icons.keyboard_arrow_down_rounded, size: 16),
                    style: TextStyle(
                      fontFamily: AppFonts.body,
                      fontFamilyFallback: const [AppFonts.arabic],
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color:
                          context.isDark ? AppColors.honey : AppColors.espresso,
                    ),
                    items: periodChoices,
                    onChanged: onPeriodChanged,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.goalsReadBooks,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textSecondary,
                      ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: context.surfaceAltColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StepperButton(
                      icon: Icons.remove_rounded,
                      onTap: target > 0 ? onDecrement : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        '$target',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                    ),
                    _StepperButton(
                      icon: Icons.add_rounded,
                      isPrimaryAccent: true,
                      onTap: onIncrement,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  l10n.goalsCompleted(completed, target),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                ),
              ),
              Text(
                l10n.goalsTarget(target),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: context.borderColor.withAlpha(110),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.honey),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            footerText,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool isPrimaryAccent;

  const _StepperButton({
    required this.icon,
    this.onTap,
    this.isPrimaryAccent = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final color = isPrimaryAccent && context.isDark
        ? AppColors.honey
        : (enabled
            ? context.textPrimary
            : context.textSecondary.withAlpha(100));
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}

class _BookDeadlineGoalCard extends StatelessWidget {
  final LibraryEntryModel entry;
  final DateTime? deadline;
  final String? formattedDate;
  final VoidCallback onEditTap;
  final VoidCallback onDeleteTap;

  const _BookDeadlineGoalCard({
    required this.entry,
    required this.deadline,
    required this.formattedDate,
    required this.onEditTap,
    required this.onDeleteTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final book = entry.book;
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final currentDeadline = deadline;
    final daysLeft = currentDeadline?.difference(todayStart).inDays;

    String? paceSummary;
    if (daysLeft != null) {
      if (daysLeft < 0) {
        paceSummary = l10n.daysOverdue(daysLeft.abs());
      } else if (daysLeft == 0) {
        paceSummary = l10n.dueToday;
      } else if (entry.totalPages > 0) {
        final remainingPages =
            (entry.totalPages - entry.currentPage).clamp(1, entry.totalPages);
        final pagesPerDay = (remainingPages / daysLeft).ceil();
        paceSummary = l10n.daysLeftPace(daysLeft, pagesPerDay);
      } else {
        paceSummary = l10n.daysLeft(daysLeft);
      }
    }

    final pillBg =
        context.isDark ? const Color(0xFF2B2314) : const Color(0xFFFAF0CF);

    return HiveCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.surfaceAltColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCoverArt.book(book, width: 58, height: 82),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.byAuthor(book.author),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        deadline == null
                            ? l10n.percentReadNoDeadline(entry.progressPercent)
                            : l10n.readingDeadline,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    color: context.textSecondary,
                  ),
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEditTap();
                    } else {
                      onDeleteTap();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(l10n.editLabel),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(l10n.deleteLabel),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (deadline == null)
            HiveButton(
              label: l10n.setFinishByDate,
              variant: HiveButtonVariant.outlined,
              height: 40,
              borderRadius: 10,
              leadingIcon: Icons.calendar_today_outlined,
              onPressed: onEditTap,
            )
          else ...[
            Row(
              children: [
                Text(
                  l10n.finishBy,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: onEditTap,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_month_outlined,
                            size: 15,
                            color: context.isDark
                                ? AppColors.honey
                                : AppColors.espresso,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              formattedDate!,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: context.isDark
                                    ? AppColors.honey
                                    : AppColors.espresso,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.edit_outlined,
                            size: 15,
                            color: context.isDark
                                ? AppColors.honey
                                : AppColors.espresso,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (paceSummary != null) ...[
              const SizedBox(height: 8),
              Text(
                paceSummary,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Gives the id of the book the reader wants to finish by a date.
class _GoalBookPicker extends StatelessWidget {
  final List<LibraryEntryModel> books;
  const _GoalBookPicker({required this.books});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HiveSheetHeader(title: l10n.addGoalBook),
        const SizedBox(height: 8),
        if (books.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              l10n.noGoalBooksToAdd,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        for (final LibraryEntryModel(:book, :status) in books)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: BookCoverArt.book(
              book,
              width: 38,
              height: 56,
              borderRadius: 6,
            ),
            title:
                Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              '${book.author} · ${localizedReadingShelf(l10n, status)}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Icon(
              Icons.add_circle_outline_rounded,
              color: context.accentText,
            ),
            onTap: () => Navigator.of(context).pop(book.id),
          ),
      ],
    );
  }
}
