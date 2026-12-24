/// Initials shown in avatars, for example "LN" for "Lina Noui".
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return 'BH';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

/// Keeps user names and phone numbers in reading order inside Arabic text.
String leftToRight(String text) => '\u2066$text\u2069';

String groupThousands(int value) => value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );

String formatDa(int priceDa) => '${groupThousands(priceDa)} DA';

/// Compact age of a date. `localizedRelativeTime` translates it for display.
String timeAgoLabel(DateTime? date, {DateTime? now}) {
  if (date == null) return '';
  final local = date.toLocal();
  final elapsed = (now ?? DateTime.now()).difference(local);
  if (elapsed.inMinutes < 1) return 'Just now';
  if (elapsed.inHours < 1) return '${elapsed.inMinutes}m ago';
  if (elapsed.inDays < 1) return '${elapsed.inHours}h ago';
  if (elapsed.inDays < 7) return '${elapsed.inDays}d ago';
  return '${local.day}/${local.month}/${local.year}';
}

DateTime? parseDate(Object? value) =>
    DateTime.tryParse(value?.toString() ?? '')?.toLocal();
