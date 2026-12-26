import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import 'book_cover_art.dart';

/// The top of a card, lit in the colour of the book on it.
class CoverStage extends StatelessWidget {
  final BookCloth cloth;
  final Widget child;
  const CoverStage({super.key, required this.cloth, required this.child});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.6],
            colors: [
              Color.alphaBlend(cloth.start.withAlpha(120), context.cardColor),
              context.cardColor,
            ],
          ),
        ),
        child: child,
      );
}
