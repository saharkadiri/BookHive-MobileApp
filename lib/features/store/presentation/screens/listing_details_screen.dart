import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/genre_localization.dart';
import '../../../../core/localization/listing_localization.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_dialogs.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../logic/exchange_cubit.dart';
import '../../logic/store_bloc.dart';

class ListingDetailsScreen extends StatelessWidget {
  final String listingId;
  const ListingDetailsScreen({super.key, required this.listingId});

  Future<void> _toggleSaved(
    BuildContext context,
    StoreListingModel listing,
  ) async {
    final l10n = AppLocalizations.of(context);
    final result = await addAndWait(
      context.read<StoreBloc>(),
      StoreListingSaveToggled(listing),
      resultOf: (state) => state.lastResult,
    );
    if (!context.mounted) return;
    if (result.success) {
      MySnackBar.showSuccess(
        context,
        listing.isSaved ? l10n.listingUnsaved : l10n.listingSaved,
      );
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final store = context.watch<StoreBloc>().state;
    final listing = store.findById(listingId);
    final userId = context.select((AuthBloc bloc) => bloc.state.user?.id);

    if (listing == null) {
      return Scaffold(
        appBar: const HiveAppBar(showBack: true),
        body: Center(
          child: store.status.isLoading
              ? const CircularProgressIndicator()
              : Text(l10n.listingNotFound),
        ),
      );
    }

    final isSale = listing.isForSale;
    final isOwn = listing.sellerId == userId;

    return Scaffold(
      appBar: HiveAppBar(
        showBack: true,
        extraActions: [
          if (!isOwn)
            IconButton(
              tooltip: listing.isSaved ? l10n.unsaveListing : l10n.saveListing,
              onPressed: () => _toggleSaved(context, listing),
              icon: Icon(
                listing.isSaved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: listing.isSaved ? AppColors.honey : null,
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: _MainAction(listing: listing, isOwn: isOwn),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          HivePageTitle(
            title: isSale ? l10n.bookForSaleTitle : l10n.exchangeListingTitle,
            subtitle: l10n.listedByReader,
          ),
          const SizedBox(height: 16),
          HiveCard(
            onTap: () =>
                context.push(AppRoutes.bookDetailsPath(listing.bookId)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCoverArt.listing(listing, width: 104, height: 150),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        localizedListingType(l10n, listing).toUpperCase(),
                        style: text.labelSmall
                            ?.copyWith(color: context.accentText),
                      ),
                      const SizedBox(height: 6),
                      Text(listing.title, style: text.titleLarge),
                      const SizedBox(height: 4),
                      Text(listing.author, style: text.bodySmall),
                      const SizedBox(height: 10),
                      Text(
                        isSale ? listing.formattedPrice : l10n.openToSwap,
                        style: text.titleMedium,
                      ),
                      if (!isSale &&
                          (listing.exchangeNote?.trim().isNotEmpty ?? false))
                        Text(listing.exchangeNote!, style: text.bodySmall),
                      const SizedBox(height: 6),
                      Text(
                        localizedListingCondition(l10n, listing.condition),
                        style: text.titleSmall,
                      ),
                      if (listing.status != ListingStatus.available)
                        Text(
                          localizedListingStatus(l10n, listing.status),
                          style: text.titleSmall
                              ?.copyWith(color: AppColors.danger),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          HiveCard(
            onTap: () => context.push(
              isOwn
                  ? AppRoutes.myStore
                  : AppRoutes.storefrontPath(listing.sellerId),
            ),
            child: Row(
              children: [
                ReaderCircleAvatar(
                  initials: listing.sellerInitials,
                  imageUrl: listing.sellerAvatarUrl,
                  radius: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${listing.sellerName} · ${leftToRight('@${listing.sellerUsername}')}',
                        style: text.titleSmall,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (listing.sellerReviewCount > 0)
                            '★ ${listing.sellerRating.toStringAsFixed(1)} · ${l10n.storeReviewsCount(listing.sellerReviewCount)}'
                          else
                            l10n.noSellerReviews,
                          if (listing.sellerCity.isNotEmpty) listing.sellerCity,
                        ].join(' · '),
                        style: text.bodySmall,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        l10n.viewStoreOf(listing.sellerFirstName),
                        style: text.titleSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(l10n.aboutThisCopy, style: text.titleLarge),
          const SizedBox(height: 8),
          Text(
            listing.description,
            style: text.bodyMedium?.copyWith(color: context.textSecondary),
          ),
          const SizedBox(height: 16),
          HiveCard(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localizedGenre(l10n, listing.genre),
                    style: text.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (listing.format.isNotEmpty)
                        localizedFormat(l10n, listing.format),
                      if (listing.language.isNotEmpty)
                        localizedLanguage(l10n, listing.language),
                    ].join(' · '),
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MainAction extends StatelessWidget {
  final StoreListingModel listing;
  final bool isOwn;
  const _MainAction({required this.listing, required this.isOwn});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget button(String label, VoidCallback? onPressed) =>
        HiveButton(label: label, borderRadius: 14, onPressed: onPressed);

    if (isOwn) {
      return button(
        l10n.manageListing,
        () => context.push(AppRoutes.manageListingPath(listing.id)),
      );
    }
    if (listing.status != ListingStatus.available) {
      return button(localizedListingStatus(l10n, listing.status), null);
    }
    if (listing.isForSale) {
      return listing.sellerPhone.trim().isEmpty
          ? button(l10n.noPhoneNumber, null)
          : button(
              l10n.contactSeller,
              () => showSellerContactSheet(context, listing: listing),
            );
    }
    final userId = context.select((AuthBloc bloc) => bloc.state.user?.id ?? '');
    final waiting = context
        .watch<ExchangeCubit>()
        .state
        .sent(userId)
        .where((p) => p.isPending && p.listingId == listing.id)
        .firstOrNull;
    return waiting == null
        ? button(
            l10n.proposeExchange,
            () => context.push(AppRoutes.proposeExchangePath(listing.id)),
          )
        : button(
            l10n.viewYourOffer,
            () => context.push(AppRoutes.exchangeProposalPath(waiting.id)),
          );
  }
}
