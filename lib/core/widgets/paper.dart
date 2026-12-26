import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Text for paper: dark in both themes.
TextTheme paperText(BuildContext context) => Theme.of(context).textTheme.apply(
      bodyColor: AppColors.espresso,
      displayColor: AppColors.inkSoft,
    );

BoxDecoration paperDecoration(
  BuildContext context, {
  BorderRadius borderRadius = const BorderRadius.all(Radius.circular(8)),
}) =>
    BoxDecoration(
      color: context.paperColor,
      borderRadius: borderRadius,
      boxShadow: const [
        BoxShadow(
          color: Color(0x38000000),
          blurRadius: 5,
          offset: Offset(0, 2),
        ),
      ],
    );

/// A sheet from a notebook: ruled lines and a red margin.
class NotePaper extends StatelessWidget {
  /// Above the ruled text, such as the page number.
  final Widget? header;
  final String text;

  /// Below the ruled text, such as the date.
  final Widget? footer;

  const NotePaper({super.key, this.header, required this.text, this.footer});

  static const _margin = 26.0;

  @override
  Widget build(BuildContext context) {
    const fontSize = 15.0;
    const lineHeight = 1.7;
    return DecoratedBox(
      decoration: paperDecoration(context),
      child: CustomPaint(
        painter: _MarginPainter(
          isRtl: Directionality.of(context) == TextDirection.rtl,
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            _margin + 12,
            10,
            14,
            12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header != null) header!,
              CustomPaint(
                painter: _RulesPainter(
                  MediaQuery.textScalerOf(context).scale(fontSize) * lineHeight,
                ),
                child: Text(
                  text,
                  style: paperText(context).bodyMedium?.copyWith(
                        fontSize: fontSize,
                        height: lineHeight,
                      ),
                ),
              ),
              if (footer != null) ...[const SizedBox(height: 8), footer!],
            ],
          ),
        ),
      ),
    );
  }
}

class _MarginPainter extends CustomPainter {
  final bool isRtl;
  const _MarginPainter({required this.isRtl});

  static final _red = Paint()..color = AppColors.inkRule.withAlpha(150);

  @override
  void paint(Canvas canvas, Size size) {
    final x = isRtl ? size.width - NotePaper._margin : NotePaper._margin;
    canvas.drawRect(Rect.fromLTWH(x, 0, 1.2, size.height), _red);
  }

  @override
  bool shouldRepaint(_MarginPainter old) => old.isRtl != isRtl;
}

class _RulesPainter extends CustomPainter {
  final double spacing;
  const _RulesPainter(this.spacing);

  static final _blue = Paint()..color = const Color(0x4D7C9CB5);

  @override
  void paint(Canvas canvas, Size size) {
    for (var y = spacing; y < size.height + 1; y += spacing) {
      canvas.drawRect(Rect.fromLTWH(0, y - 2, size.width, 1), _blue);
    }
  }

  @override
  bool shouldRepaint(_RulesPainter old) => old.spacing != spacing;
}

/// A price on a paper tag with a hole for its string.
class PriceTag extends StatelessWidget {
  final String label;

  /// An offer to swap has another colour than a price.
  final bool isSwap;

  const PriceTag({super.key, required this.label, this.isSwap = false});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return CustomPaint(
      painter: _TagPainter(
        color: isSwap ? AppColors.honeySoft : AppColors.honey,
        hole: context.cardColor,
        isRtl: Directionality.of(context) == TextDirection.rtl,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(25, 5, 12, 5),
        child: Text(
          label,
          style: text.titleSmall?.copyWith(
            color: AppColors.espresso,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _TagPainter extends CustomPainter {
  final Color color;
  final Color hole;
  final bool isRtl;
  _TagPainter({required this.color, required this.hole, required this.isRtl});

  late final _fill = Paint()..color = color;
  late final _hole = Paint()..color = hole;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (isRtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas
      ..drawPath(
        Path()
          ..moveTo(12, 0)
          ..lineTo(size.width - 4, 0)
          ..quadraticBezierTo(size.width, 0, size.width, 4)
          ..lineTo(size.width, size.height - 4)
          ..quadraticBezierTo(
              size.width, size.height, size.width - 4, size.height)
          ..lineTo(12, size.height)
          ..lineTo(0, size.height / 2)
          ..close(),
        _fill,
      )
      ..drawCircle(Offset(14, size.height / 2), 3.2, _hole)
      ..restore();
  }

  @override
  bool shouldRepaint(_TagPainter old) =>
      old.color != color || old.hole != hole || old.isRtl != isRtl;
}

/// The library card of a reader: who they are on paper, with a barcode.
class ReaderCard extends StatelessWidget {
  final Widget avatar;
  final String name;

  /// Short lines below the name, such as the username and the city.
  final List<String> facts;
  final String bio;
  final List<String> genres;

  /// Decides the bars, so a reader always has the same card.
  final String code;

  const ReaderCard({
    super.key,
    required this.avatar,
    required this.name,
    required this.facts,
    required this.code,
    this.bio = '',
    this.genres = const [],
  });

  @override
  Widget build(BuildContext context) {
    final text = paperText(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: paperDecoration(
        context,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: context.woodEdgeColor,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_stories_rounded,
                  size: 16,
                  color: AppColors.honey,
                ),
                const SizedBox(width: 8),
                Text(
                  'BookHive',
                  style: text.titleSmall?.copyWith(color: AppColors.onWood),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
            child: Row(
              children: [
                avatar,
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: text.headlineSmall?.copyWith(
                            color: AppColors.espresso,
                          )),
                      const SizedBox(height: 4),
                      for (final fact in facts)
                        Text(fact, style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1.4, color: AppColors.inkRule),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (bio.isNotEmpty) ...[
                  Text(
                    '“$bio”',
                    style: text.bodyMedium?.copyWith(
                      fontFamily: AppFonts.serif,
                      fontFamilyFallback: const [AppFonts.arabic],
                      fontStyle: FontStyle.italic,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (genres.isNotEmpty) ...[
                  Text(
                    genres.join(' · '),
                    style:
                        text.titleSmall?.copyWith(color: AppColors.honeyDark),
                  ),
                  const SizedBox(height: 12),
                ],
                CustomPaint(
                  size: const Size(150, 26),
                  painter: _BarcodePainter(code),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BarcodePainter extends CustomPainter {
  final String code;
  const _BarcodePainter(this.code);

  static final _ink = Paint()..color = AppColors.espresso.withAlpha(200);

  @override
  void paint(Canvas canvas, Size size) {
    var x = 0.0;
    for (var i = 0; x < size.width; i++) {
      final unit = code.isEmpty ? i : code.codeUnitAt(i % code.length) + i;
      final bar = 1.0 + unit % 3;
      canvas.drawRect(Rect.fromLTWH(x, 0, bar, size.height), _ink);
      x += bar + 1.5 + unit % 4;
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter old) => old.code != code;
}
