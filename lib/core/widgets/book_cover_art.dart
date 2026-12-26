import 'dart:math';
import 'package:flutter/material.dart';
import '../models/book_model.dart';
import '../models/exchange_proposal_model.dart';
import '../models/listing_model.dart';
import '../theme/app_theme.dart';

/// The colours of a drawn book. Books that only have the standard yellow get
/// one of several bookbinding colours, always the same one for a title.
class BookCloth {
  final Color start;
  final Color end;
  final Color text;
  const BookCloth(this.start, this.end, [this.text = const Color(0xFFFFF3DC)]);

  static const _standard = Color(0xFFF6C619);
  static const _cloths = [
    BookCloth(Color(0xFF8C2F39), Color(0xFF641F29)),
    BookCloth(Color(0xFF2F5D50), Color(0xFF1E4038)),
    BookCloth(Color(0xFF2E4A6B), Color(0xFF1D3049)),
    BookCloth(Color(0xFFF2C230), Color(0xFFDDA31A), Color(0xFF261A0F)),
    BookCloth(Color(0xFFA8492B), Color(0xFF7D331D)),
    BookCloth(Color(0xFF5B3A5E), Color(0xFF3D2540)),
    BookCloth(Color(0xFF256A74), Color(0xFF174850)),
    BookCloth(Color(0xFFE9D9B8), Color(0xFFD5BF94), Color(0xFF3A2A1A)),
  ];

  /// One of the bookbinding colours, in turn.
  static BookCloth at(int index) => _cloths[index % _cloths.length];

  static BookCloth of(String title, Color start, Color end, Color text) {
    if (start != _standard) return BookCloth(start, end, text);
    final sum = title.codeUnits.fold(0, (a, unit) => (a * 31 + unit) % 9973);
    return _cloths[sum % _cloths.length];
  }
}

class BookCoverArt extends StatelessWidget {
  final String title;
  final String author;
  final Color startColor;
  final Color endColor;
  final Color textColor;
  final String topLabel;
  final double width;
  final double height;

  /// Square at the spine, slightly rounded at the open side.
  static const _shape = BorderRadius.horizontal(
    left: Radius.circular(3),
    right: Radius.circular(7),
  );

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
    this.imageUrl,
  });

  BookCoverArt.book(
    BookModel book, {
    super.key,
    this.width = 76,
    this.height = 112,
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
  }) {
    final book = proposal.offeredBook;
    if (book != null) {
      return BookCoverArt.book(book, width: width, height: height);
    }
    return BookCoverArt(
      title: proposal.offeredTitle,
      author: '',
      startColor: const Color(0xFF8A7B6A),
      endColor: const Color(0xFF6B5E50),
      width: width,
      height: height,
    );
  }

  BookCoverArt.listing(
    StoreListingModel listing, {
    super.key,
    this.width = 76,
    this.height = 112,
  })  : title = listing.title,
        author = listing.author,
        startColor = listing.coverStartColor,
        endColor = listing.coverEndColor,
        textColor = listing.coverTextColor,
        topLabel = listing.genre == 'Nonfiction' ? '' : 'A NOVEL',
        imageUrl = listing.imageUrl;

  BookCloth get cloth => BookCloth.of(title, startColor, endColor, textColor);

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        borderRadius: _shape,
        boxShadow: [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 7,
            offset: Offset(1, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: _shape,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url == null || url.isEmpty)
              _drawnCover()
            else
              Image.network(
                url,
                fit: BoxFit.cover,
                semanticLabel: title,
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : _drawnCover(),
                errorBuilder: (_, __, ___) => _drawnCover(),
              ),
            // The fold beside the spine, and light on the front.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  stops: [0, 0.025, 0.05, 0.075, 0.5, 1],
                  colors: [
                    Color(0x33000000),
                    Color(0x26FFFFFF),
                    Color(0x38000000),
                    Color(0x1FFFFFFF),
                    Color(0x00FFFFFF),
                    Color(0x14000000),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawnCover() {
    final ink = cloth.text;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cloth.start, cloth.end],
        ),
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
              ? const EdgeInsets.fromLTRB(6, 5, 4, 5)
              : veryCompact
                  ? const EdgeInsets.fromLTRB(12, 9, 8, 9)
                  : compact
                      ? const EdgeInsets.fromLTRB(13, 11, 9, 11)
                      : const EdgeInsets.fromLTRB(20, 18, 14, 18);

          return Stack(
            children: [
              if (!isMini)
                Positioned.fill(
                  left: compact ? 9 : 14,
                  top: compact ? 5 : 8,
                  right: compact ? 5 : 8,
                  bottom: compact ? 5 : 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: ink.withAlpha(90)),
                    ),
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
                            color: ink.withAlpha(190),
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
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    color: ink,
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
                                    fontFamily: AppFonts.serif,
                                    fontFamilyFallback: const [AppFonts.arabic],
                                    fontWeight: FontWeight.w700,
                                    height: 1.15,
                                  ),
                                ),
                              ),
                              if (!isMini) ...[
                                SizedBox(height: compact ? 4 : 6),
                                Container(
                                  width: 1.2,
                                  height: veryCompact ? 8 : (compact ? 14 : 26),
                                  color: ink.withAlpha(130),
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
                            color: ink.withAlpha(210),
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
