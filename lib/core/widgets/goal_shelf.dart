import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'book_cover_art.dart';
import 'book_progress.dart';

/// A reading goal as a small shelf: a place for every book of the goal, and
/// a book in it for every one read. Large goals show a progress bar.
class GoalShelf extends StatelessWidget {
  final int completed;
  final int target;
  const GoalShelf({super.key, required this.completed, required this.target});

  static const _most = 24;

  @override
  Widget build(BuildContext context) {
    if (target <= 0 || target > _most) {
      return BookProgress(value: target <= 0 ? 0 : completed / target);
    }
    return CustomPaint(
      size: const Size(double.infinity, 50),
      painter: _GoalPainter(
        completed: min(completed, target),
        target: target,
        wood: context.woodColor,
        gap: context.textSecondary.withAlpha(200),
        isRtl: Directionality.of(context) == TextDirection.rtl,
      ),
    );
  }
}

class _GoalPainter extends CustomPainter {
  final int completed;
  final int target;
  final Color wood;
  final Color gap;
  final bool isRtl;

  _GoalPainter({
    required this.completed,
    required this.target,
    required this.wood,
    required this.gap,
    required this.isRtl,
  });

  final _fill = Paint();
  late final _outline = Paint()
    ..color = gap
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (isRtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    const board = 6.0;
    final floor = size.height - board;
    final place = min(26.0, size.width / target);
    for (var i = 0; i < target; i++) {
      final height = 32 + (i * 7) % 10;
      final book = RRect.fromLTRBAndCorners(
        i * place + 1,
        floor - height,
        (i + 1) * place - 1,
        floor,
        topLeft: const Radius.circular(2.5),
        topRight: const Radius.circular(2.5),
      );
      if (i < completed) {
        final cloth = BookCloth.at(i);
        canvas.drawRRect(book, _fill..color = cloth.start);
        for (final y in [5.0, height - 6.0]) {
          canvas.drawRect(
            Rect.fromLTWH(book.left, floor - height + y, book.width, 1.2),
            _fill..color = cloth.text.withAlpha(170),
          );
        }
      } else {
        canvas.drawRRect(book.deflate(0.7), _outline);
      }
    }
    canvas
      ..drawRRect(
        RRect.fromLTRBR(
            0, floor, size.width, size.height, const Radius.circular(2)),
        _fill..color = wood,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_GoalPainter old) =>
      old.completed != completed ||
      old.target != target ||
      old.wood != wood ||
      old.gap != gap ||
      old.isRtl != isRtl;
}
