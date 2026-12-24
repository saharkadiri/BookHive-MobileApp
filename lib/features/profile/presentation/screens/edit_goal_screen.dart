import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../../library/logic/library_bloc.dart';
import '../../logic/goals_cubit.dart';

/// Chooses the day a book should be finished.
class EditGoalScreen extends StatefulWidget {
  final String bookId;

  const EditGoalScreen({super.key, required this.bookId});

  @override
  State<EditGoalScreen> createState() => _EditGoalScreenState();
}

class _EditGoalScreenState extends State<EditGoalScreen> {
  late final DateTime _firstDate;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final existing =
        context.read<GoalsCubit>().state.deadlineFor(widget.bookId);
    _selectedDate =
        existing ?? DateTime(today.year, today.month, today.day + 14);
    // An overdue date stays visible, but only days from today can be chosen.
    _firstDate = _selectedDate.isBefore(today) ? _selectedDate : today;
  }

  void _leave() =>
      context.canPop() ? context.pop() : context.go(AppRoutes.myGoals);

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final date = fullDate(context, _selectedDate);
    await context
        .read<GoalsCubit>()
        .setBookDeadline(widget.bookId, _selectedDate);
    if (!mounted) return;
    MySnackBar.showSuccess(context, l10n.goalDateSaved(date));
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final libraryBook = context.select(
      (LibraryBloc bloc) => bloc.state.entries
          .where((entry) => entry.book.id == widget.bookId)
          .firstOrNull
          ?.book,
    );
    final catalogBook = context.select(
      (BookCatalogBloc bloc) => bloc.state.findById(widget.bookId),
    );
    final book = libraryBook ?? catalogBook;

    if (book == null) {
      return Scaffold(
        appBar: HiveAppBar(showBack: true, title: l10n.editGoalTitle),
        body: Center(child: Text(l10n.bookNotFound)),
      );
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Scaffold(
      appBar: HiveAppBar(showBack: true, title: l10n.editGoalTitle),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          HiveCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCoverArt.book(book, width: 66, height: 94),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(book.title, style: text.titleMedium),
                      const SizedBox(height: 3),
                      Text(l10n.byAuthor(book.author), style: text.bodySmall),
                      const SizedBox(height: 4),
                      Text(l10n.readingDeadline, style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            fullDate(context, _selectedDate),
            style: text.titleSmall?.copyWith(color: context.accentText),
          ),
          const SizedBox(height: 10),
          HiveCard(
            padding: const EdgeInsets.all(6),
            child: Theme(
              data: Theme.of(context).copyWith(
                datePickerTheme: DatePickerThemeData(
                  dayShape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  dayBackgroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? AppColors.honey
                        : null,
                  ),
                  dayForegroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? AppColors.espresso
                        : states.contains(WidgetState.disabled)
                            ? context.textSecondary.withAlpha(110)
                            : context.textPrimary,
                  ),
                ),
              ),
              // British English starts the week on Monday, like the design.
              child: Localizations.override(
                context: context,
                locale:
                    l10n.localeName == 'en' ? const Locale('en', 'GB') : null,
                child: CalendarDatePicker(
                  initialDate: _selectedDate,
                  firstDate: _firstDate,
                  lastDate: DateTime(today.year + 5, 12, 31),
                  selectableDayPredicate: (day) =>
                      !day.isBefore(today) || day == _firstDate,
                  onDateChanged: (date) => setState(() => _selectedDate = date),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          MyProgressButton(
            label: l10n.saveChanges,
            borderRadius: 14,
            onPressedAsync: _save,
          ),
          const SizedBox(height: 10),
          HiveButton(
            label: l10n.cancel,
            variant: HiveButtonVariant.outlined,
            borderRadius: 14,
            height: 48,
            onPressed: _leave,
          ),
        ],
      ),
    );
  }
}
