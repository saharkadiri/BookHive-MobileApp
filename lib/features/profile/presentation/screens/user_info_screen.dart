import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/localization/relative_time_localization.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../../core/widgets/star_rating_bar.dart';
import '../../../../core/widgets/store_listing_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../../store/logic/store_bloc.dart';

/// User Info
class UserInfoScreen extends StatelessWidget {
  final String userId;
  const UserInfoScreen({super.key, required this.userId});

  void _showContactSheet(
    BuildContext context,
    UserModel reader,
    String phone,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Contact ${reader.fullName}',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Contact happens directly outside BookHive. Copy the phone number to coordinate pickup or delivery.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              HiveCard(
                color: ctx.surfaceAltColor,
                child: Row(
                  children: [
                    const Icon(Icons.phone_outlined,
                        color: AppColors.honeyDark),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        phone,
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              HiveButton(
                label: 'Copy phone number',
                leadingIcon: Icons.copy_rounded,
                borderRadius: 12,
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: phone));
                  if (!context.mounted || !ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  MySnackBar.showSuccess(context, 'Copied $phone');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currentUserId =
        context.select((AuthBloc b) => b.state.user?.id ?? '');
    final reader = context.select(
      (BookCatalogBloc b) => b.state.findReaderById(userId),
    );
    final listings = context.select(
      (StoreBloc b) => b.state.listingsForUser(userId),
    );
    final activeListings = listings
        .where((listing) => listing.status == ListingStatus.available)
        .toList();
    final contactListings = activeListings
        .where(
          (listing) =>
              listing.isForSale && listing.sellerPhone.trim().isNotEmpty,
        )
        .toList();
    final contactListing =
        contactListings.isEmpty ? null : contactListings.first;

    if (reader == null) {
      return const Scaffold(
        appBar: HiveAppBar(showBack: true),
        body: Center(child: Text('Reader not found.')),
      );
    }

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
        children: [
          // Main Reader
          HiveCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    HexAvatar(initials: reader.initials, size: 58),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reader.fullName,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (reader.city.isNotEmpty) reader.city,
                              if (reader.memberSinceYear > 0)
                                'Member since ${reader.memberSinceYear}',
                            ].isEmpty
                                ? 'BookHive reader'
                                : [
                                    if (reader.city.isNotEmpty) reader.city,
                                    if (reader.memberSinceYear > 0)
                                      'Member since ${reader.memberSinceYear}',
                                  ].join(' · '),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 6),
                          StarRatingDisplay(
                            rating: reader.sellerRating,
                            iconSize: 15,
                            suffixText:
                                '${reader.sellerRating.toStringAsFixed(1)} (${reader.sellerReviewCount} reviews)',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _MetricCell(
                      value: '${reader.booksSold}',
                      label: 'Books sold',
                    ),
                    Container(
                      height: 30,
                      width: 1,
                      color: context.borderColor,
                    ),
                    _MetricCell(
                      value: reader.responseRate.isEmpty
                          ? '—'
                          : reader.responseRate,
                      label: 'Response rate',
                    ),
                    Container(
                      height: 30,
                      width: 1,
                      color: context.borderColor,
                    ),
                    _MetricCell(
                      value: reader.avgReplyTime.isEmpty
                          ? '—'
                          : reader.avgReplyTime,
                      label: 'Avg. reply',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (contactListing != null && userId != currentUserId)
                  HiveButton(
                    label: l10n.contactSeller,
                    borderRadius: 12,
                    height: 46,
                    onPressed: () => _showContactSheet(
                      context,
                      reader,
                      contactListing.sellerPhone,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Reader ratings
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Reader ratings',
                  style: Theme.of(context).textTheme.titleMedium),
              Text('${reader.sellerReviewCount} reviews',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          HiveCard(
            child: Row(
              children: [
                Column(
                  children: [
                    Text(
                      reader.sellerRating.toStringAsFixed(1),
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    StarRatingDisplay(
                        rating: reader.sellerRating, iconSize: 13),
                  ],
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: RatingBreakdownBars(breakdown: reader.ratingBreakdown),
                ),
              ],
            ),
          ),

          // Active books
          if (activeListings.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('Books from ${reader.firstName}',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...activeListings.map(
              (l) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: StoreListingCard(
                  listing: l,
                  actionLabel: l10n.viewBookDetails,
                  onActionTap: () =>
                      context.push(AppRoutes.listingDetailsPath(l.id)),
                ),
              ),
            ),
          ],

          // Recent feedback
          const SizedBox(height: 14),
          Text(l10n.recentFeedback,
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (reader.recentFeedback.isEmpty)
            HiveCard(
              child: Text(
                l10n.noFeedbackComments,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            ...reader.recentFeedback.map(
              (fb) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: HiveCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          HexAvatar(initials: fb.reviewerInitials, size: 34),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(fb.reviewerName,
                                    style:
                                        Theme.of(context).textTheme.titleSmall),
                                Text(
                                    '${fb.city} · ${localizedRelativeTime(l10n, fb.timeAgo)}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                          StarRatingDisplay(
                              rating: fb.rating.toDouble(), iconSize: 13),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(fb.comment,
                          style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  final String value;
  final String label;
  const _MetricCell({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
