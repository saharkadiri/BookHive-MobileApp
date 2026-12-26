import 'dart:math';
import 'package:flutter/material.dart';
import '../models/book_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'book_cover_art.dart';

/// A wooden bookcase. Its [children] are beams, shelves and edges.
class Bookcase extends StatelessWidget {
  final List<Widget> children;
  const Bookcase({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final side = BorderSide(color: context.woodEdgeColor, width: 7);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.woodBackColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x38000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(border: Border(left: side, right: side)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...children,
            const _Wood(child: SizedBox(height: 14)),
          ],
        ),
      ),
    );
  }
}

/// The board above a shelf, with the name of the shelf carved in it.
class ShelfBeam extends StatelessWidget {
  final String title;
  final String eyebrow;
  final String? actionLabel;
  final VoidCallback? onAction;

  const ShelfBeam({
    super.key,
    required this.title,
    required this.eyebrow,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return _Wood(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 12, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eyebrow,
                    style:
                        text.labelSmall?.copyWith(color: AppColors.honeySoft),
                  ),
                  Text(
                    title,
                    style: text.titleLarge?.copyWith(
                      color: AppColors.onWood,
                      shadows: const [
                        Shadow(color: Colors.black54, offset: Offset(0, 1)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (actionLabel != null)
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.onWood,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
          ],
        ),
      ),
    );
  }
}

/// The open space of a shelf. [child] stands on the board below it.
class ShelfNiche extends StatelessWidget {
  final Widget child;

  /// Paper labels on the front of the board, one under each book.
  final Widget? labels;

  const ShelfNiche({super.key, required this.child, this.labels});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0, 0.22, 1],
              colors: [
                Color.alphaBlend(Colors.black45, context.woodBackColor),
                context.woodBackColor,
                Color.alphaBlend(
                  AppColors.honey.withAlpha(context.isDark ? 22 : 30),
                  context.woodBackColor,
                ),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: child,
          ),
        ),
        _Wood(
          isLit: true,
          child: labels == null
              ? const SizedBox(height: 12)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 7, 16, 8),
                  child: labels,
                ),
        ),
      ],
    );
  }
}

/// A board with a light top edge, a dark lower edge and wood grain.
class _Wood extends StatelessWidget {
  final Widget child;

  /// Lamplight falls on the top edge.
  final bool isLit;

  const _Wood({required this.child, this.isLit = false});

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _WoodPainter(
          face: context.woodColor,
          edge: context.woodEdgeColor,
          isLit: isLit,
        ),
        child: child,
      );
}

class _WoodPainter extends CustomPainter {
  final Color face;
  final Color edge;
  final bool isLit;
  _WoodPainter({required this.face, required this.edge, required this.isLit});

  final _paint = Paint();
  late final _grain = Paint()
    ..color = edge.withAlpha(110)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.9;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas
      ..save()
      ..clipRect(area)
      ..drawRect(area, _paint..color = face);
    for (var y = 6.0, i = 0; y < size.height; y += 7, i++) {
      final wave = 2.5 + (i * 5) % 4;
      canvas.drawPath(
        Path()
          ..moveTo(0, y)
          ..cubicTo(size.width * 0.3, y - wave, size.width * (0.4 + i % 3 / 10),
              y + wave, size.width, y - wave / 2),
        _grain,
      );
    }
    canvas
      ..drawRect(
        Rect.fromLTWH(0, 0, size.width, isLit ? 2.5 : 1),
        _paint..color = Colors.white.withAlpha(isLit ? 70 : 40),
      )
      ..drawRect(
        Rect.fromLTWH(0, size.height - 3, size.width, 3),
        _paint..color = Colors.black.withAlpha(60),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_WoodPainter old) =>
      old.face != face || old.edge != edge || old.isLit != isLit;
}

/// A tappable book on a shelf that reads as one button.
class _ShelfButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Widget child;
  const _ShelfButton({
    required this.label,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(onTap: onTap, child: child),
      );
}

/// A book with its front to the reader.
class ShelfCover extends StatelessWidget {
  final BookModel book;
  final double width;

  /// Read out by screen readers.
  final String label;
  final VoidCallback onTap;

  /// Shown on a bookmark that hangs out of the book.
  final int? percent;

  const ShelfCover({
    super.key,
    required this.book,
    required this.width,
    required this.label,
    required this.onTap,
    this.percent,
  });

  @override
  Widget build(BuildContext context) => _ShelfButton(
        label: label,
        onTap: onTap,
        child: Stack(
          children: [
            BookCoverArt.book(book, width: width, height: width * 1.5),
            if (percent != null)
              PositionedDirectional(
                top: 0,
                end: 7,
                child: BookmarkRibbon(percent: percent!),
              ),
          ],
        ),
      );
}

/// A small ribbon with the percentage read.
class BookmarkRibbon extends StatelessWidget {
  final int percent;
  const BookmarkRibbon({super.key, required this.percent});

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: const _RibbonPainter(),
        child: Container(
          width: 32,
          padding: const EdgeInsets.fromLTRB(1, 7, 1, 14),
          child: Text(
            '$percent%',
            textAlign: TextAlign.center,
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      );
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter();

  static final _fill = Paint()..color = AppColors.danger;

  /// Keeps the ribbon visible on a red book.
  static final _edge = Paint()
    ..color = AppColors.onWood
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2;

  @override
  void paint(Canvas canvas, Size size) {
    final ribbon = Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height - 7)
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..drawPath(ribbon, _fill)
      ..drawPath(ribbon, _edge);
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => false;
}

/// A book seen from its back. Thick books are wider, and heights differ a
/// little, like on a real shelf.
class ShelfSpine extends StatelessWidget {
  final BookModel book;
  final String label;
  final VoidCallback onTap;

  const ShelfSpine({
    super.key,
    required this.book,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cloth = BookCloth.of(
      book.title,
      book.coverStartColor,
      book.coverEndColor,
      book.coverTextColor,
    );
    final width = 48 + min(book.pages, 700) / 700 * 14;
    final height = 126 + (book.title.length * 7) % 25;
    final band = Container(
      height: 5,
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: cloth.text.withAlpha(150)),
        ),
      ),
    );
    return _ShelfButton(
      label: label,
      onTap: onTap,
      child: Container(
        width: width - 2,
        height: height.toDouble(),
        margin: const EdgeInsetsDirectional.only(end: 2),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: cloth.start,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          boxShadow: const [
            BoxShadow(color: Color(0x59000000), blurRadius: 4),
          ],
        ),
        // The back of a book is round.
        foregroundDecoration: const BoxDecoration(
          borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
          gradient: LinearGradient(
            stops: [0, 0.3, 0.6, 1],
            colors: [
              Color(0x52000000),
              Color(0x24FFFFFF),
              Color(0x00000000),
              Color(0x5C000000),
            ],
          ),
        ),
        child: Column(
          children: [
            band,
            Expanded(
              child: RotatedBox(
                quarterTurns: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Center(
                    child: Text(
                      book.title,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        color: cloth.text,
                        fontFamily: AppFonts.serif,
                        fontFamilyFallback: const [AppFonts.arabic],
                        fontSize: 13,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            band,
          ],
        ),
      ),
    );
  }
}

/// The free place on a shelf where a new book goes.
class ShelfAddSlot extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const ShelfAddSlot({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        child: Material(
          color: Colors.white.withAlpha(20),
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
            side: BorderSide(color: AppColors.honeySoft.withAlpha(150)),
          ),
          child: InkWell(
            onTap: onTap,
            child: const SizedBox(
              width: 48,
              height: 132,
              child: Icon(Icons.add_rounded, color: AppColors.honeySoft),
            ),
          ),
        ),
      );
}

/// A small paper label on the front of a shelf.
class ShelfLabel extends StatelessWidget {
  final List<Widget> children;
  const ShelfLabel({super.key, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        decoration: BoxDecoration(
          color: context.paperColor,
          borderRadius: BorderRadius.circular(3),
          boxShadow: const [
            BoxShadow(color: Color(0x40000000), offset: Offset(0, 1)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      );
}

/// A card from a library's card index: the title, a red line, the details.
class IndexCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? trailing;

  const IndexCard({
    super.key,
    required this.title,
    required this.children,
    this.trailing,
  });

  /// Text for paper: dark in both themes.
  static TextTheme inkText(BuildContext context) =>
      Theme.of(context).textTheme.apply(
            bodyColor: AppColors.espresso,
            displayColor: AppColors.inkSoft,
          );

  @override
  Widget build(BuildContext context) {
    final text = inkText(context);
    return Container(
      decoration: BoxDecoration(
        color: context.paperColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 9, 4, 6),
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          Container(height: 1.4, color: AppColors.inkRule),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 7, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}
