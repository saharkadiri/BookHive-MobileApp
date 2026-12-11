import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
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
    final currentUserId =
        context.select((AuthBloc b) => b.state.user?.id ?? '');

    return Scaffold(
      appBar: const HiveAppBar(),
      body: BlocBuilder<StoreBloc, StoreState>(
        builder: (context, state) {
          final listings = state.browseListings;
          final uniqueOwners = <String,
              ({String id, String name, String username, String initials})>{};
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
              Stack(
                clipBehavior: Clip.none,
                children: [
                  HiveSearchBar(
                    controller: _searchCtrl,
                    hint: l10n.searchStoreHint,
                    onChanged: (v) =>
                        context.read<StoreBloc>().add(StoreQueryChanged(v)),
                    onFilterTap: () => context.push(AppRoutes.storeFilters),
                  ),
                  if (state.activeFilterCount > 0)
                    Positioned(
                      right: 2,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.honey,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: AppColors.espresso,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          '${state.activeFilterCount}',
                          style: const TextStyle(
                            color: AppColors.espresso,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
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
                                    owner.name,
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
