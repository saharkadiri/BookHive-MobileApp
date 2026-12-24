import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import '../../l10n/app_localizations.dart';
import '../utils/formatters.dart';
import 'relative_time_localization.dart';

String _locale(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

/// "Oct 24", or "Oct 24, 2025" for another year.
String shortDate(BuildContext context, DateTime date) {
  final format = date.year == DateTime.now().year
      ? DateFormat.MMMd(_locale(context))
      : DateFormat.yMMMd(_locale(context));
  return format.format(date);
}

String fullDate(BuildContext context, DateTime date) =>
    DateFormat.yMMMd(_locale(context)).format(date);

/// "5 min ago", "yesterday"-style ages for a week, then the date.
String relativeDate(BuildContext context, DateTime? date) {
  if (date == null) return '';
  if (DateTime.now().difference(date).inDays >= 7) {
    return shortDate(context, date);
  }
  return localizedRelativeTime(
    AppLocalizations.of(context),
    timeAgoLabel(date),
  );
}
