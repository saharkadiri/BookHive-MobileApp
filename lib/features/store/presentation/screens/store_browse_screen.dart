import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/error_localization.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/store_listing_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../premium/logic/packages_cubit.dart';
import '../../logic/store_bloc.dart';

class StoreBrowseScreen extends StatefulWidget {
  const StoreBrowseScreen({super.key});

  @override
  State<StoreBrowseScreen> createState() => _StoreBrowseScreenState();
}

class _StoreBrowseScreenState extends State<StoreBrowseScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final bloc = context.read<StoreBloc>()..add(const StoreLoadRequested());
    await bloc.stream.firstWhere((state) => !state.status.isLoading);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final userId = context.select((AuthBloc bloc) => bloc.state.user?.id);
    final isAdFree = context.select((PackagesCubit c) => c.state.isAdFree);
    final state = context.watch<StoreBloc>().state;
    final listings = state.browseListings;
    final sponsored = isAdFree ? null : state.sponsoredFor(userId).firstOrNull;

    final query = state.query.trim().toLowerCase();
    final owners = <String, StoreListingModel>{};
    final types = <String, Set<ListingType>>{};
    for (final listing in state.listings) {
      if (listing.status == ListingStatus.available &&
          (query.isEmpty ||
              listing.sellerName.toLowerCase().contains(query) ||
              listing.sellerUsername.toLowerCase().contains(query))) {
        owners.putIfAbsent(listing.sellerId, () => listing);
        types.putIfAbsent(listing.sellerId, () => {}).add(listing.type);
      }
    }

    Widget card(StoreListingModel listing, {bool isSponsored = false}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: StoreListingCard(
            listing: listing,
            isOwnListing: listing.sellerId == userId,
            isSponsored: isSponsored,
            actionLabel: l10n.viewBookDetails,
            onActionTap: () =>
                context.push(AppRoutes.listingDetailsPath(listing.id)),
          ),
        );

    return Scaffold(
      appBar: const HiveAppBar(),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
          children: [
            Text(l10n.storeTitle, style: text.headlineMedium),
            const SizedBox(height: 2),
            Text(l10n.storeSubtitle, style: text.bodySmall),
            const SizedBox(height: 14),
            HiveButton(
              label: l10n.viewMyStore,
              trailingIcon: Icons.arrow_forward_rounded,
              borderRadius: 14,
              height: 46,
              onPressed: () => context.push(AppRoutes.myStore),
            ),
            const SizedBox(height: 12),
            HiveSearchBar(
              controller: _searchCtrl,
              hint: l10n.searchStoreHint,
              filledWarm: false,
              onChanged: (value) =>
                  context.read<StoreBloc>().add(StoreQueryChanged(value)),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 8,
                children: [
                  for (final (value, label) in [
                    ('All listings', l10n.allListings),
                    ('For sale', l10n.forSale),
                    ('For exchange', l10n.forExchange),
                    ('Saved', l10n.savedListingsTab),
                  ])
                    HiveChip(
                      label: label,
                      isSelected: state.activeFilter == value,
                      onTap: () => context
                          .read<StoreBloc>()
                          .add(StoreFilterChanged(value)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            HiveButton(
              label: state.activeFilterCount == 0
                  ? l10n.storeFiltersButton
                  : '${l10n.storeFiltersButton} (${state.activeFilterCount})',
              variant: HiveButtonVariant.outlined,
              height: 44,
              borderRadius: 14,
              onPressed: () => context.push(AppRoutes.storeFilters),
            ),
            const SizedBox(height: 18),
            if (sponsored != null) card(sponsored, isSponsored: true),
            Text(l10n.fromTheHive, style: text.titleLarge),
            const SizedBox(height: 10),
            if (state.listings.isEmpty && state.status.isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.listings.isEmpty && state.status.isFailure)
              HiveEmptyState(
                title: l10n.couldNotLoad,
                subtitle: localizedError(l10n, state.errorMessage ?? ''),
                primaryLabel: l10n.retry,
                onPrimaryTap: _refresh,
              )
            else if (listings.isEmpty)
              HiveEmptyState(
                title: l10n.noAvailableBooks,
                subtitle: l10n.noStoreResults,
                primaryLabel: l10n.filterResetFilters,
                onPrimaryTap: () {
                  _searchCtrl.clear();
                  context.read<StoreBloc>()
                    ..add(const StoreQueryChanged(''))
                    ..add(const StoreFiltersReset());
                },
              )
            else
              ...listings.map(card),
            if (owners.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(l10n.storeOwners, style: text.titleLarge),
              const SizedBox(height: 10),
              for (final owner in owners.values.take(5))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: HiveCard(
                    onTap: () => context.push(
                      owner.sellerId == userId
                          ? AppRoutes.myStore
                          : AppRoutes.storefrontPath(owner.sellerId),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ReaderCircleAvatar(
                          initials: owner.sellerInitials,
                          imageUrl: owner.sellerAvatarUrl,
                          radius: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${owner.sellerName} · ${leftToRight('@${owner.sellerUsername}')}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                types[owner.sellerId]!.length == 2
                                    ? l10n.storeOwnerBoth
                                    : owner.isForSale
                                        ? l10n.storeOwnerSale
                                        : l10n.storeOwnerExchange,
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, size: 20),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
