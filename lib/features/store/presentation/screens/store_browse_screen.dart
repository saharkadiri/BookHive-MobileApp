import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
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
import '../../logic/store_bloc.dart';

/// Store browse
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currentUserId = context.select((AuthBloc b) => b.state.user?.id ?? '');

    return Scaffold(
      appBar: const HiveAppBar(),
      body: BlocBuilder<StoreBloc, StoreState>(
        builder: (context, state) {
          final listings = state.browseListings;
          final uniqueOwners =
              <String, ({String id, String name, String username, String initials})>{};
          for (final l in state.listings) {
            uniqueOwners.putIfAbsent(
              l.sellerId,
              () => (
                id: l.sellerId,
                name: l.sellerName,
                username: l.sellerUsername,
                initials: l.sellerInitials,
              ),
            );
          }

          final filterSummary = state.activeFilterCount > 0
              ? '${state.activeFilterCount} active · tap to edit'
              : 'Genre, condition & price';

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            children: [
              Text(
                l10n.storeTitle,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 2),
              Text(
                l10n.storeSubtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              HiveButton(
                label: l10n.viewMyStore,
                trailingIcon: Icons.arrow_forward_rounded,
                variant: HiveButtonVariant.outlined,
                borderRadius: 14,
                height: 46,
                onPressed: () => context.push(AppRoutes.myStore),
              ),
              const SizedBox(height: 12),
              HiveSearchBar(
                controller: _searchCtrl,
                hint: l10n.searchStoreHint,
                onChanged: (v) =>
                    context.read<StoreBloc>().add(StoreQueryChanged(v)),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All listings', 'For sale', 'For exchange']
                      .map(
                        (f) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: HiveChip(
                            label: f,
                            isSelected: state.activeFilter == f,
                            onTap: () => context
                                .read<StoreBloc>()
                                .add(StoreFilterChanged(f)),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 10),
              HiveCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                onTap: () => context.push(AppRoutes.storeFilters),
                child: Row(
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      size: 18,
                      color: state.activeFilterCount > 0
                          ? AppColors.honeyDark
                          : context.textPrimary,
                    ),
                    const SizedBox(width: 8),
                    Text(l10n.filtersLabel,
                        style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        filterSummary,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: state.activeFilterCount > 0
                                  ? AppColors.honeyDark
                                  : context.textSecondary,
                              fontWeight: state.activeFilterCount > 0
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                            ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        color: context.textSecondary),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(l10n.fromTheHive,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              if (listings.isEmpty)
                HiveEmptyState.variant(
                  HiveEmptyVariant.noAvailableBooks,
                  onPrimaryTap: () {
                    _searchCtrl.clear();
                    context.read<StoreBloc>()
                      ..add(const StoreQueryChanged(''))
                      ..add(const StoreFiltersReset());
                  },
                )
              else
                ...listings.map(
                  (listing) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: StoreListingCard(
                      listing: listing,
                      isOwnListing: listing.sellerId == currentUserId,
                      actionLabel: 'View book details',
                      onActionTap: () => context.push(
                        AppRoutes.listingDetailsPath(listing.id),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Text(l10n.storeOwners,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              ...uniqueOwners.values.take(3).map(
                    (owner) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: HiveCard(
                        onTap: () =>
                            context.push(AppRoutes.userInfoPath(owner.id)),
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            HexAvatar(initials: owner.initials, size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${owner.name} · @${owner.username}',
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Store owner · Sale & exchange',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.storefront_outlined,
                                size: 18, color: AppColors.honeyDark),
                          ],
                        ),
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
