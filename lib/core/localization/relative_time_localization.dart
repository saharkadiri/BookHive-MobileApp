import '../../l10n/app_localizations.dart';

String localizedRelativeTime(AppLocalizations l10n, String value) {
  final normalized = value.trim().toLowerCase();
  if (normalized == 'just now') return l10n.justNow;
  if (normalized == 'updated just now') return l10n.updatedJustNow;
  if (normalized == 'edited just now') return l10n.editedJustNow;
  if (normalized == 'updated today') return l10n.updatedToday;

  final match = RegExp(r'^(\d+)(m|h|d) ago$').firstMatch(normalized);
  if (match == null) return value;
  final count = int.parse(match.group(1)!);
  return switch (match.group(2)) {
    'm' => l10n.minutesAgo(count),
    'h' => l10n.hoursAgo(count),
    _ => l10n.daysAgo(count),
  };
}
