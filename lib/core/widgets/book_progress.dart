import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// How far a book is read, with a bookmark at the page reached.
class BookProgress extends StatelessWidget {
  final double value;

  /// The part still to read. The default suits cards.
  final Color? trackColor;

  const BookProgress({super.key, required this.value, this.trackColor});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: const Size(double.infinity, 18),
        painter: _ProgressPainter(
          value: value.clamp(0, 1),
          track: trackColor ?? context.borderColor,
          isRtl: Directionality.of(context) == TextDirection.rtl,
        ),
      );
}

class _ProgressPainter extends CustomPainter {
  final double value;
  final Color track;
  final bool isRtl;

  _ProgressPainter({
    required this.value,
    required this.track,
    required this.isRtl,
  });

  static final _done = Paint()..color = AppColors.honey;
  static final _ribbon = Paint()..color = AppColors.inkRule;
  late final _rest = Paint()..color = track;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (isRtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    const ribbonWidth = 9.0;
    final x = ribbonWidth / 2 + (size.width - ribbonWidth) * value;
    final middle = size.height / 2;
    RRect bar(double width) => RRect.fromLTRBR(
          0,
          middle - 3,
          width,
          middle + 3,
          const Radius.circular(3),
        );
    canvas
      ..drawRRect(bar(size.width), _rest)
      ..drawRRect(bar(x), _done)
      ..drawPath(
        Path()
          ..moveTo(x - ribbonWidth / 2, 1)
          ..lineTo(x + ribbonWidth / 2, 1)
          ..lineTo(x + ribbonWidth / 2, size.height - 1)
          ..lineTo(x, size.height - 5)
          ..lineTo(x - ribbonWidth / 2, size.height - 1)
          ..close(),
        _ribbon,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ProgressPainter old) =>
      old.value != value || old.track != track || old.isRtl != isRtl;
}
