import 'package:flutter/material.dart';
import '../models/listing_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../localization/listing_localization.dart';
import '../../l10n/app_localizations.dart';
import 'book_cover_art.dart';
import 'hex_avatar.dart';
import 'hive_button.dart';
import 'hive_card.dart';

class StoreListingCard extends StatelessWidget {
  final StoreListingModel listing;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  /// Shown in the top corner, such as a menu.
  final Widget? trailing;
  final bool isOwnListing;
  final bool isSponsored;

  const StoreListingCard({
    super.key,
    required this.listing,
    this.actionLabel,
    this.onActionTap,
    this.trailing,
    this.isOwnListing = false,
    this.isSponsored = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final condition = localizedListingCondition(l10n, listing.condition);
    final badgeLabel = listing.isForSale
        ? l10n.listingSaleCondition(condition)
        : l10n.listingExchangeCondition(condition);

    return HiveCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCoverArt.listing(
                listing,
                width: 68,
                height: 98,
                borderRadius: 9,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: listing.isForSale
                            ? AppColors.honeySoft
                            : context.surfaceAltColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isSponsored ? l10n.sponsoredLabel : badgeLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: listing.isForSale
                              ? AppColors.espresso
                              : context.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      listing.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      listing.author,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      localizedListingPrice(l10n, listing),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: listing.isForSale
                                ? context.textPrimary
                                : context.accentText,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isOwnListing
                          ? l10n.listingStatusCondition(
                              condition,
                              localizedListingStatus(l10n, listing.status),
                            )
                          : l10n.listingFromSeller(listing.sellerName),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 12),
            HiveButton(
              label: actionLabel!,
              variant: HiveButtonVariant.outlined,
              height: 42,
              borderRadius: 12,
              onPressed: onActionTap,
            ),
          ],
        ],
      ),
    );
  }
}

/// A copy of a book for sale. Tapping it opens the listing.
class SellerRowCard extends StatelessWidget {
  final StoreListingModel listing;
  final bool isOwnListing;
  final VoidCallback onContactTap;
  final VoidCallback onTap;

  const SellerRowCard({
    super.key,
    required this.listing,
    this.isOwnListing = false,
    required this.onContactTap,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canContact = !isOwnListing &&
        listing.isForSale &&
        listing.status == ListingStatus.available &&
        listing.sellerPhone.trim().isNotEmpty;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.borderColor)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                HexAvatar(initials: listing.sellerInitials, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.sellerName,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        [
                          if (listing.sellerCity.isNotEmpty) listing.sellerCity,
                          localizedListingCondition(l10n, listing.condition),
                        ].join(' · '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      listing.formattedPrice,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    if (listing.sellerReviewCount > 0)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 13, color: AppColors.star),
                          const SizedBox(width: 3),
                          Text(
                            '${listing.sellerRating} (${listing.sellerReviewCount})',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded,
                    size: 20, color: context.textSecondary),
              ],
            ),
            if (canContact) ...[
              const SizedBox(height: 10),
              HiveButton(
                label: l10n.contactSeller,
                variant: HiveButtonVariant.outlined,
                height: 38,
                borderRadius: 10,
                onPressed: onContactTap,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
