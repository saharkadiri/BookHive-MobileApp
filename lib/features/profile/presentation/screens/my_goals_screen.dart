import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../library/logic/library_bloc.dart';
import '../../logic/goals_cubit.dart';
import '../../../../l10n/app_localizations.dart';

/// My Goals screen (Screens 50 & 52 in BookHive UI/UX).
class MyGoalsScreen extends StatelessWidget {
  const MyGoalsScreen({super.key});

  static const _monthShortNamesEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const _monthShortNamesFr = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  List<String> _months(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'fr'
          ? _monthShortNamesFr
          : _monthShortNamesEn;

  String _formatDate(DateTime date, List<String> months) =>
      '${date.day} ${months[date.month - 1]} ${date.year}';

  String _formatToday(DateTime now, List<String> months, String todayLabel) =>
      '$todayLabel, ${now.day} ${months[now.month - 1]}';

  int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  Future<void> _showDeleteGoalSheet(
    BuildContext context,
    LibraryEntryModel entry,
  ) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final highlightBg =
            ctx.isDark ? const Color(0xFF2B2415) : const Color(0xFFFAF1D1);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delete goal?',
                  style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Remove this finishing goal? Your book and reading history will stay in My Library.',
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: ctx.textSecondary,
                      ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: highlightBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '${entry.book.title} · Finishing goal',
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: HiveButton(
                        label: 'Cancel',
                        variant: HiveButtonVariant.outlined,
                        height: 46,
                        borderRadius: 12,
                        onPressed: () => Navigator.of(ctx).pop(false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: HiveButton(
                        label: 'Delete Goal',
                        variant: HiveButtonVariant.danger,
                        height: 46,
                        borderRadius: 12,
                        onPressed: () => Navigator.of(ctx).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed == true && context.mounted) {
      await context.read<GoalsCubit>().removeBookDeadline(entry.book.id);
      if (context.mounted) {
        MySnackBar.showInfo(
          context,
          'Removed finishing goal for "${entry.book.title}".',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final months = _months(context);
    final user = context.watch<AuthBloc>().state.user;
    final libState = context.watch<LibraryBloc>().state;
    final goalsState = context.watch<GoalsCubit>().state;

    final now = DateTime.now();
    final yearlyTarget = goalsState.yearlyTarget > 0
        ? goalsState.yearlyTarget
        : (user?.yearlyGoalTarget ?? 0);
    final monthlyTarget = goalsState.monthlyTarget > 0
        ? goalsState.monthlyTarget
        : (user?.monthlyGoalTarget ?? 0);

    final finishedInYear = libState.finished.length;
    final finishedInMonth = libState.finished.length;

    final yearOptions = [now.year - 1, now.year, now.year + 1];
    final currentReads = libState.reading;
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
                  fontFamily: 'Georgia',
                ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.goalsSubtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),

          // Yearly reading target card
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

          // Monthly reading target card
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

          // Finish a book by... header
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.goalsFinishBy,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Flexible(
                child: Text(
                  _formatToday(
                    now,
                    months,
                    Localizations.localeOf(context).languageCode == 'fr'
                        ? 'Aujourd’hui'
                        : 'Today',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.goalsFinishLine,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),

          if (currentReads.isEmpty)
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
            ...currentReads.map((entry) {
              final deadline = goalsState.deadlineFor(entry.book.id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _BookDeadlineGoalCard(
                  entry: entry,
                  deadline: deadline,
                  formattedDate:
                      deadline == null ? null : _formatDate(deadline, months),
                  onEditTap: () =>
                      context.push(AppRoutes.editGoalPath(entry.book.id)),
                  onDeleteTap: deadline == null
                      ? null
                      : () => _showDeleteGoalSheet(context, entry),
                ),
              );
            }),

          const SizedBox(height: 8),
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
  final VoidCallback? onDeleteTap;

  const _BookDeadlineGoalCard({
    required this.entry,
    required this.deadline,
    required this.formattedDate,
    required this.onEditTap,
    this.onDeleteTap,
  });

  @override
  Widget build(BuildContext context) {
    final book = entry.book;
    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);
    final currentDeadline = deadline;
    final daysLeft = currentDeadline == null
        ? null
        : currentDeadline.difference(todayStart).inDays;

    String? paceSummary;
    if (daysLeft != null) {
      if (daysLeft < 0) {
        paceSummary = '${daysLeft.abs()} days overdue';
      } else if (daysLeft == 0) {
        paceSummary = 'Due today';
      } else if (entry.totalPages > 0) {
        final remainingPages =
            (entry.totalPages - entry.currentPage).clamp(1, entry.totalPages);
        final pagesPerDay = (remainingPages / daysLeft).ceil();
        paceSummary = '$daysLeft days left · $pagesPerDay pages a day';
      } else {
        paceSummary = '$daysLeft days left';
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
                BookCoverArt(
                  title: book.title,
                  author: book.author,
                  startColor: book.coverStartColor,
                  endColor: book.coverEndColor,
                  textColor: book.coverTextColor,
                  width: 58,
                  height: 82,
                ),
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
                        'by ${book.author}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        deadline == null
                            ? '${entry.progressPercent}% read · No deadline yet'
                            : 'Reading deadline',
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
                    } else if (value == 'delete' && onDeleteTap != null) {
                      onDeleteTap!();
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit deadline'),
                    ),
                    if (onDeleteTap != null)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete goal'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (deadline == null)
            HiveButton(
              label: 'Set finish-by date',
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
                  'Finish by',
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
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: HiveButton(
                    label: 'Edit',
                    variant: HiveButtonVariant.outlined,
                    height: 40,
                    borderRadius: 10,
                    onPressed: onEditTap,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: HiveButton(
                    label: 'Delete',
                    variant: HiveButtonVariant.outlined,
                    height: 40,
                    borderRadius: 10,
                    foregroundColor: AppColors.danger,
                    onPressed: onDeleteTap,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
