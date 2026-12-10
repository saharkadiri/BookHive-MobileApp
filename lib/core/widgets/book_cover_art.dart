import 'package:flutter/material.dart';

/// Stylized book cover widget matching BookHive's clean editorial mockups.
class BookCoverArt extends StatelessWidget {
  final String title;
  final String author;
  final Color startColor;
  final Color endColor;
  final Color textColor;
  final String topLabel;
  final double width;
  final double height;
  final double borderRadius;

  const BookCoverArt({
    super.key,
    required this.title,
    required this.author,
    required this.startColor,
    required this.endColor,
    this.textColor = Colors.white,
    this.topLabel = 'A NOVEL',
    this.width = 76,
    this.height = 112,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [startColor, endColor],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(28),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth.isFinite ? constraints.maxWidth : width;
          final h =
          constraints.maxHeight.isFinite ? constraints.maxHeight : height;

          final isMini = w < 56 || h < 76;
          final veryCompact = w < 74 || h < 102;
          final compact = w < 115 || h < 150;

          final padding = isMini
              ? const EdgeInsets.fromLTRB(7, 5, 4, 5)
              : veryCompact
              ? const EdgeInsets.fromLTRB(8, 6, 6, 6)
              : compact
              ? const EdgeInsets.fromLTRB(10, 8, 8, 8)
              : const EdgeInsets.fromLTRB(13, 12, 11, 12);

          return Stack(
            children: [
              Positioned(
                left: isMini ? 3.5 : 5,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 1.4,
                  color: Colors.white.withAlpha(45),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: padding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (!compact) ...[
                        Text(
                          topLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            color: textColor.withAlpha(190),
                            fontSize: 8.5,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Expanded(
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  maxLines: isMini ? 3 : 3,
                                  overflow: TextOverflow.ellipsis,
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: isMini
                                        ? 8.5
                                        : veryCompact
                                        ? 9.5
                                        : compact
                                        ? 11.5
                                        : 14.5,
                                    fontWeight: FontWeight.w800,
                                    height: 1.12,
                                    fontFamily: 'Georgia',
                                  ),
                                ),
                              ),
                              if (!isMini) ...[
                                SizedBox(height: compact ? 4 : 6),
                                Container(
                                  width: compact ? 12 : 18,
                                  height: 1.1,
                                  color: textColor.withAlpha(130),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (!isMini) ...[
                        const SizedBox(height: 4),
                        Text(
                          author,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            color: textColor.withAlpha(210),
                            fontSize: veryCompact
                                ? 7.5
                                : compact
                                ? 8.5
                                : 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}