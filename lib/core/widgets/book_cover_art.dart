import 'dart:math';
import 'package:flutter/material.dart';
import '../models/book_model.dart';
import '../models/exchange_proposal_model.dart';
import '../models/listing_model.dart';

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

  /// A real cover or photo. The drawn cover shows while it loads or fails.
  final String? imageUrl;

  const BookCoverArt({
    super.key,
    required this.title,
    required this.author,
    required this.startColor,
    required this.endColor,
    this.textColor = Colors.white,
    this.topLabel = '',
    this.width = 76,
    this.height = 112,
    this.borderRadius = 10,
    this.imageUrl,
  });

  BookCoverArt.book(
    BookModel book, {
    super.key,
    this.width = 76,
    this.height = 112,
    this.borderRadius = 10,
  })  : title = book.title,
        author = book.author,
        startColor = book.coverStartColor,
        endColor = book.coverEndColor,
        textColor = book.coverTextColor,
        topLabel = book.genre == 'Nonfiction' ? '' : 'A NOVEL',
        imageUrl = book.coverUrl;

  /// The offered book, or a plain cover with its typed title.
  factory BookCoverArt.offered(
    ExchangeProposalModel proposal, {
    double width = 76,
    double height = 112,
    double borderRadius = 10,
  }) {
    final book = proposal.offeredBook;
    if (book != null) {
      return BookCoverArt.book(book,
          width: width, height: height, borderRadius: borderRadius);
    }
    return BookCoverArt(
      title: proposal.offeredTitle,
      author: '',
      startColor: const Color(0xFF8A7B6A),
      endColor: const Color(0xFF6B5E50),
      width: width,
      height: height,
      borderRadius: borderRadius,
    );
  }

  BookCoverArt.listing(
    StoreListingModel listing, {
    super.key,
    this.width = 76,
    this.height = 112,
    this.borderRadius = 10,
  })  : title = listing.title,
        author = listing.author,
        startColor = listing.coverStartColor,
        endColor = listing.coverEndColor,
        textColor = listing.coverTextColor,
        topLabel = listing.genre == 'Nonfiction' ? '' : 'A NOVEL',
        imageUrl = listing.imageUrl;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    if (url == null || url.isEmpty) return _drawnCover();
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.network(
        url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        semanticLabel: title,
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : _drawnCover(),
        errorBuilder: (_, __, ___) => _drawnCover(),
      ),
    );
  }

  Widget _drawnCover() {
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
          final w =
              constraints.maxWidth.isFinite ? constraints.maxWidth : width;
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
                      if (!compact && topLabel.isNotEmpty) ...[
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
                                    fontSize: _titleSize(
                                      w - padding.horizontal,
                                      isMini
                                          ? 8.5
                                          : veryCompact
                                              ? 9.5
                                              : compact
                                                  ? 11.5
                                                  : 16,
                                    ),
                                    fontWeight: FontWeight.w800,
                                    height: 1.12,
                                  ),
                                ),
                              ),
                              if (!isMini) ...[
                                SizedBox(height: compact ? 4 : 6),
                                Container(
                                  width: 1.2,
                                  height: veryCompact ? 8 : (compact ? 14 : 26),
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

  /// Shrinks the title until its longest word fits on one line.
  double _titleSize(double width, double preferred) {
    final longest = title
        .split(RegExp(r'\s+'))
        .fold<int>(1, (length, word) => max(length, word.length));
    return min(preferred, width / (longest * 0.74));
  }
}
