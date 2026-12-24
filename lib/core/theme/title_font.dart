import 'package:flutter/material.dart';

/// Shows the titles below it in another font of the design, for example the
/// rounded one on book pages.
class TitleFont extends StatelessWidget {
  final String fontFamily;
  final Widget child;
  const TitleFont({super.key, required this.fontFamily, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    TextStyle? font(TextStyle? style) =>
        style?.copyWith(fontFamily: fontFamily);
    return Theme(
      data: theme.copyWith(
        textTheme: text.copyWith(
          headlineLarge: font(text.headlineLarge),
          headlineMedium: font(text.headlineMedium),
          headlineSmall: font(text.headlineSmall),
          titleLarge: font(text.titleLarge),
          titleMedium: font(text.titleMedium),
        ),
      ),
      child: child,
    );
  }
}
