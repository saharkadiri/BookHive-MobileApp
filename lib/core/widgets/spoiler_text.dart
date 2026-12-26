import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show Bidi;
import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/spoiler_markup.dart';

/// Shows a post with its hidden passages blurred until the reader taps them.
class SpoilerText extends StatefulWidget {
  final String text;

  /// Blurs the whole text, for a post marked as a spoiler.
  final bool hideAll;

  /// Shows the text in book italics.
  final bool isQuote;

  const SpoilerText({
    super.key,
    required this.text,
    this.hideAll = false,
    this.isQuote = false,
  });

  @override
  State<SpoilerText> createState() => _SpoilerTextState();
}

class _SpoilerTextState extends State<SpoilerText> {
  bool _allRevealed = false;
  final _revealed = <int>{};

  @override
  void didUpdateWidget(SpoilerText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _allRevealed = false;
      _revealed.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = Theme.of(context).textTheme.bodyMedium;
    final style = widget.isQuote
        ? body?.copyWith(
            fontFamily: AppFonts.serif,
            fontFamilyFallback: const [AppFonts.arabic],
            fontStyle: FontStyle.italic,
            fontSize: 16,
            height: 1.5,
          )
        : body;
    final label = AppLocalizations.of(context).spoilerReveal;

    if (widget.hideAll && !_allRevealed) {
      return Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => setState(() => _allRevealed = true),
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: double.infinity,
                child: _blurred(widget.text.replaceAll('||', ''), style),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.espresso.withAlpha(220),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.honey,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final parts = parseSpoilers(widget.text);
    return Text.rich(
      // Readers write in several languages, whatever the app is set to.
      textDirection: Bidi.detectRtlDirectionality(widget.text)
          ? TextDirection.rtl
          : TextDirection.ltr,
      TextSpan(
        style: style,
        children: [
          for (final (index, part) in parts.indexed)
            if (!part.isHidden || _revealed.contains(index))
              TextSpan(text: part.text)
            else
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Semantics(
                  button: true,
                  label: label,
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () => setState(() => _revealed.add(index)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: AppColors.honey.withAlpha(50),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: _blurred(part.text, style),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _blurred(String text, TextStyle? style) => ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Text(text, style: style),
      );
}
