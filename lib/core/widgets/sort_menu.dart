import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// The "Sort by" pill. The first option means no sorting.
class SortMenu extends StatelessWidget {
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onSelected;

  const SortMenu({
    super.key,
    required this.value,
    required this.options,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDefault = value == options.keys.first;
    return PopupMenuButton<String>(
      tooltip: l10n.sortBy,
      onSelected: onSelected,
      color: context.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: context.borderColor),
      ),
      itemBuilder: (_) => [
        for (final option in options.entries)
          PopupMenuItem(
            value: option.key,
            height: 42,
            child: Row(
              children: [
                Expanded(child: Text(option.value)),
                if (option.key == value)
                  const Icon(Icons.check_rounded, size: 18),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: context.borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isDefault
                  ? l10n.sortBy
                  : l10n.sortPrefix(options[value] ?? value),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down_rounded,
                size: 16, color: context.textPrimary),
          ],
        ),
      ),
    );
  }
}
