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

/// Reusable StoreListingCard shared across Store Browse (16) and My Store (21).
class StoreListingCard extends StatelessWidget {
  final StoreListingModel listing;
  final String actionLabel;
  final VoidCallback onActionTap;
  final bool isOwnListing;

  const StoreListingCard({
    super.key,
    required this.listing,
    required this.actionLabel,
    required this.onActionTap,
    this.isOwnListing = false,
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
              BookCoverArt(
                title: listing.title,
                author: listing.author,
                startColor: listing.coverStartColor,
                endColor: listing.coverEndColor,
                textColor: listing.coverTextColor,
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
                        badgeLabel,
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
                      listing.formattedPrice,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: listing.isForSale
                                ? context.textPrimary
                                : AppColors.honeyDark,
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
            ],
          ),
          const SizedBox(height: 12),
          HiveButton(
            label: actionLabel,
            variant: HiveButtonVariant.outlined,
            height: 42,
            borderRadius: 12,
            onPressed: onActionTap,
          ),
        ],
      ),
    );
  }
}

/// Reusable Seller row card used inside Book Details Sellers Expanded (Screen 14).
class SellerRowCard extends StatelessWidget {
  final StoreListingModel listing;
  final bool isOwnListing;
  final VoidCallback onContactTap;
  final VoidCallback onBuyTap;

  const SellerRowCard({
    super.key,
    required this.listing,
    this.isOwnListing = false,
    required this.onContactTap,
    required this.onBuyTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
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
                      '${listing.sellerCity} · ${listing.condition}',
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
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (!isOwnListing &&
                  listing.isForSale &&
                  listing.status == ListingStatus.available &&
                  listing.sellerPhone.trim().isNotEmpty) ...[
                Expanded(
                  child: HiveButton(
                    label: l10n.contactSeller,
                    variant: HiveButtonVariant.outlined,
                    height: 38,
                    borderRadius: 10,
                    onPressed: onContactTap,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: HiveButton(
                  label: isOwnListing ? l10n.manageListing : l10n.buyBook,
                  variant: HiveButtonVariant.primary,
                  height: 38,
                  borderRadius: 10,
                  onPressed: onBuyTap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
