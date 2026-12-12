import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../../library/logic/library_bloc.dart';
import '../../logic/goals_cubit.dart';

/// Edit Goal screen (Screen 51 in BookHive UI/UX).
class EditGoalScreen extends StatefulWidget {
  final String bookId;

  const EditGoalScreen({super.key, required this.bookId});

  @override
  State<EditGoalScreen> createState() => _EditGoalScreenState();
}

class _EditGoalScreenState extends State<EditGoalScreen> {
  static const _monthFullNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _monthShortNames = [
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

  static const _weekdayLabels = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

  late DateTime _selectedDate;
  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    final existing = context.read<GoalsCubit>().state.deadlineFor(widget.bookId);
    final initial = existing ?? DateTime.now().add(const Duration(days: 14));
    _selectedDate = DateTime(initial.year, initial.month, initial.day);
    _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month);
  }

  String _formatDate(DateTime date) =>
      '${date.day} ${_monthShortNames[date.month - 1]} ${date.year}';

  void _previousMonth() {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month - 1,
      );
    });
  }

  void _nextMonth() {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + 1,
      );
    });
  }

  Future<void> _save() async {
    await context
        .read<GoalsCubit>()
        .setBookDeadline(widget.bookId, _selectedDate);
    if (!mounted) return;
    MySnackBar.showSuccess(
      context,
      'Reading goal updated to ${_formatDate(_selectedDate)}.',
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final libraryEntry = context.select(
      (LibraryBloc b) {
        try {
          return b.state.entries
              .firstWhere((entry) => entry.book.id == widget.bookId);
        } catch (_) {
          return null;
        }
      },
    );
    final catalogBook = context.select(
      (BookCatalogBloc b) => b.state.findById(widget.bookId),
    );
    final book = libraryEntry?.book ?? catalogBook;

    if (book == null) {
      return const Scaffold(
        appBar: HiveAppBar(showBack: true, title: 'Edit Goal'),
        body: Center(child: Text('Book not found.')),
      );
    }

    final firstOfMonth = DateTime(_displayedMonth.year, _displayedMonth.month);
    final daysInMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    final leadingEmpty = firstOfMonth.weekday - 1; // Monday = 0
    final totalCells = leadingEmpty + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Scaffold(
      appBar: const HiveAppBar(showBack: true, title: 'Edit Goal'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          HiveCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCoverArt(
                  title: book.title,
                  author: book.author,
                  startColor: book.coverStartColor,
                  endColor: book.coverEndColor,
                  textColor: book.coverTextColor,
                  width: 66,
                  height: 94,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'by ${book.author}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Reading deadline',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _formatDate(_selectedDate),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: context.isDark
                      ? AppColors.honey
                      : context.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          HiveCard(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_monthFullNames[_displayedMonth.month - 1]} ${_displayedMonth.year}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: _previousMonth,
                          icon: const Icon(Icons.chevron_left_rounded, size: 20),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: _nextMonth,
                          icon:
                              const Icon(Icons.chevron_right_rounded, size: 20),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: _weekdayLabels
                      .map(
                        (label) => Expanded(
                          child: Center(
                            child: Text(
                              label,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                for (var row = 0; row < rows; row++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        for (var col = 0; col < 7; col++)
                          Builder(
                            builder: (context) {
                              final dayNumber = row * 7 + col - leadingEmpty + 1;
                              if (dayNumber < 1 || dayNumber > daysInMonth) {
                                return const Expanded(child: SizedBox(height: 36));
                              }
                              final cellDate = DateTime(
                                _displayedMonth.year,
                                _displayedMonth.month,
                                dayNumber,
                              );
                              final isSelected =
                                  cellDate.year == _selectedDate.year &&
                                      cellDate.month == _selectedDate.month &&
                                      cellDate.day == _selectedDate.day;
                              return Expanded(
                                child: Center(
                                  child: InkWell(
                                    onTap: () =>
                                        setState(() => _selectedDate = cellDate),
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.honey
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '$dayNumber',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: isSelected
                                              ? FontWeight.w800
                                              : FontWeight.w500,
                                          color: isSelected
                                              ? AppColors.espresso
                                              : context.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          HiveButton(
            label: 'Save Changes',
            borderRadius: 14,
            height: 48,
            onPressed: _save,
          ),
          const SizedBox(height: 10),
          HiveButton(
            label: 'Cancel',
            variant: HiveButtonVariant.outlined,
            borderRadius: 14,
            height: 48,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}
