import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../models/listing_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'book_cover_art.dart';
import 'bookshelf.dart';

/// The shop of a reader: a striped awning, a wooden sign and the books for
/// sale or exchange in the window.
class ShopFront extends StatelessWidget {
  final String name;
  final String eyebrow;
  final String countLabel;

  /// Null without reviews.
  final String? reviewsLabel;
  final List<StoreListingModel> listings;
  final ValueChanged<StoreListingModel> onOpen;

  const ShopFront({
    super.key,
    required this.name,
    required this.eyebrow,
    required this.countLabel,
    this.reviewsLabel,
    required this.listings,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
          child: Bookcase(
            children: [
              const SizedBox(height: 22),
              ShelfBeam(title: name, eyebrow: eyebrow),
              ShelfNiche(
                labels: Row(
                  children: [
                    Expanded(
                      child: Text(
                        countLabel,
                        style:
                            text.titleSmall?.copyWith(color: AppColors.onWood),
                      ),
                    ),
                    if (reviewsLabel != null) ...[
                      const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: AppColors.honey,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          reviewsLabel!,
                          style:
                              text.bodySmall?.copyWith(color: AppColors.onWood),
                        ),
                      ),
                    ],
                  ],
                ),
                child: SizedBox(
                  height: 132,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: listings.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final listing = listings[index];
                      return Align(
                        alignment: Alignment.bottomCenter,
                        child: ShelfCover(
                          cover: BookCoverArt.listing(
                            listing,
                            width: 84,
                            height: 126,
                          ),
                          label: '${listing.title}, '
                              '${AppLocalizations.of(context).byAuthor(listing.author)}',
                          onTap: () => onOpen(listing),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const _Awning(),
      ],
    );
  }
}

class _Awning extends StatelessWidget {
  const _Awning();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(8),
            bottom: Radius.circular(10),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x59000000),
              blurRadius: 5,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          child: SizedBox(
            height: 30,
            child: Row(
              children: [
                for (var i = 0; i < 11; i++)
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: i.isEven ? AppColors.honey : context.paperColor,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(10),
                        ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}
