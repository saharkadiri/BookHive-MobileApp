import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/localization/listing_localization.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_dialogs.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../logic/store_bloc.dart';

/// SSale Details and Exchangd Details
class ListingDetailsScreen extends StatelessWidget {
  final String listingId;
  const ListingDetailsScreen({super.key, required this.listingId});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final listing = context.select(
      (StoreBloc b) => b.state.findById(listingId),
    );
    final currentUserId =
        context.select((AuthBloc b) => b.state.user?.id ?? '');

    if (listing == null) {
      return Scaffold(
        appBar: const HiveAppBar(showBack: true),
        body: Center(child: Text(l10n.listingNotFound)),
      );
    }

    final isSale = listing.isForSale;
    final isOwn = listing.sellerId == currentUserId;

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: isOwn
              ? HiveButton(
                  label: l10n.manageListing,
                  borderRadius: 14,
                  onPressed: () => context.push(
                    AppRoutes.manageListingPath(listing.id),
                  ),
                )
              : !isSale
                  ? HiveButton(
                      label: 'Propose an Exchange',
                      borderRadius: 14,
                      onPressed: () => MySnackBar.showInfo(
                        context,
                        'This feature is left for Sprint 2.',
                      ),
                    )
                  : listing.status == ListingStatus.available &&
                          listing.sellerPhone.trim().isNotEmpty
                      ? HiveButton(
                          label: l10n.contactSeller,
                          borderRadius: 14,
                          onPressed: () =>
                              showSellerContactSheet(context, listing: listing),
                        )
                      : const SizedBox.shrink(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
            isSale ? 'Book for sale' : 'Exchange listing',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontFamily: 'Georgia',
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Listed by a reader in your hive',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),

          // Cover and price/swap
          HiveCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCoverArt(
                  title: listing.title,
                  author: listing.author,
                  startColor: listing.coverStartColor,
                  endColor: listing.coverEndColor,
                  textColor: listing.coverTextColor,
                  width: 84,
                  height: 122,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        localizedListingType(l10n, listing).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                          color: AppColors.honeyDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        listing.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        listing.author,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isSale ? listing.formattedPrice : 'Open to a book swap',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isSale
                            ? l10n.listingStatusCondition(
                                localizedListingCondition(
                                    l10n, listing.condition),
                                localizedListingStatus(l10n, listing.status),
                              )
                            : '${localizedListingCondition(l10n, listing.condition)} · ${localizedListingStatus(l10n, listing.status)}',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: context.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Seller info
          HiveCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ReaderCircleAvatar(
                  initials: listing.sellerInitials,
                  radius: 22,
                ),
                const SizedBox(width: 12),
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
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 14, color: AppColors.star),
                          const SizedBox(width: 3),
                          Text(
                            '${listing.sellerRating} · ${listing.sellerReviewCount} reviews · ${listing.sellerCity}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // About this copy
          Text('About this copy',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            listing.description,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
          ),
          const SizedBox(height: 16),

          HiveCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.genre,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (!isSale) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${listing.format} · ${listing.language}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
