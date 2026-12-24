/// Hidden passages are written between double bars: `The end: ||he left||.`
class SpoilerPart {
  final String text;
  final bool isHidden;
  const SpoilerPart(this.text, {this.isHidden = false});

  @override
  bool operator ==(Object other) =>
      other is SpoilerPart && other.text == text && other.isHidden == isHidden;

  @override
  int get hashCode => Object.hash(text, isHidden);

  @override
  String toString() => isHidden ? '||$text||' : text;
}

final _marker = RegExp(r'\|\|(.+?)\|\|', dotAll: true);

List<SpoilerPart> parseSpoilers(String text) {
  final parts = <SpoilerPart>[];
  var end = 0;
  for (final match in _marker.allMatches(text)) {
    if (match.start > end) {
      parts.add(SpoilerPart(text.substring(end, match.start)));
    }
    parts.add(SpoilerPart(match.group(1)!, isHidden: true));
    end = match.end;
  }
  if (end < text.length) parts.add(SpoilerPart(text.substring(end)));
  return parts;
}

/// Text safe to show in previews and alerts.
String withoutSpoilers(String text) => text.replaceAll(_marker, '▒▒▒');

/// Hides the characters from [start] to [end], or shows them again when the
/// selection is already a hidden passage.
String toggleSpoiler(String text, int start, int end) {
  final selected = text.substring(start, end);
  if (selected.trim().isEmpty) return text;
  final before = text.substring(0, start);
  final after = text.substring(end);
  if (before.endsWith('||') && after.startsWith('||')) {
    return before.substring(0, before.length - 2) +
        selected +
        after.substring(2);
  }
  return '$before||${selected.replaceAll('||', '')}||$after';
}
