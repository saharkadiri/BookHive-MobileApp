import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/ad_model.dart';
import '../../../../core/models/package_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../premium/logic/packages_cubit.dart';
import '../../../premium/presentation/screens/packages_screen.dart';
import '../../../store/logic/store_bloc.dart';
import '../../logic/ads_cubit.dart';
import 'ad_card.dart';

class AdSlot extends StatelessWidget {
  final AdPage page;
  final int index;
  final EdgeInsetsGeometry padding;

  const AdSlot({
    super.key,
    required this.page,
    this.index = 0,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final packages = context.watch<PackagesCubit>().state;
    final feed = context.watch<AdsCubit>().state;
    final userId = context.select((AuthBloc bloc) => bloc.state.user?.id);
    if (!packages.isKnown || packages.isAdFree || feed.ads == null) {
      return const SizedBox.shrink();
    }
    final ad = feed.adFor(page, index);
    if (ad != null && ad.ownerId != userId) {
      return Padding(padding: padding, child: _ReaderAd(ad: ad));
    }
    if (page != AdPage.home && page != AdPage.store) {
      return const SizedBox.shrink();
    }
    final isAdvertiser =
        packages.runningOrder(BookHivePackage.advertising) != null;
    final isAdvertisingTurn = (DateTime.now().day + page.index ~/ 2).isEven;
    return Padding(
      padding: padding,
      child: _HouseCard(
        package: isAdvertisingTurn && !isAdvertiser
            ? BookHivePackage.advertising
            : BookHivePackage.basic,
      ),
    );
  }
}

class _ReaderAd extends StatelessWidget {
  final AdModel ad;
  const _ReaderAd({required this.ad});

  void _open(BuildContext context) {
    final store = context.read<StoreBloc>();
    if (ad.opens == AdTarget.store) {
      context.push(AppRoutes.storefrontPath(ad.ownerId));
      return;
    }
    if (store.state.findById(ad.listingId!) == null) {
      store.add(const StoreLoadRequested());
    }
    context.push(AppRoutes.listingDetailsPath(ad.listingId!));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AdCard(
      ad: ad,
      onOpen: () => _open(context),
      menu: PopupMenuButton<void>(
        tooltip: l10n.adOptions,
        icon: Icon(Icons.more_vert_rounded, color: context.textSecondary),
        itemBuilder: (_) => [
          PopupMenuItem(
            onTap: () => _showReportSheet(Navigator.of(context).context, ad),
            child: Text(l10n.reportAd),
          ),
        ],
      ),
    );
  }
}

Future<void> _showReportSheet(BuildContext context, AdModel ad) async {
  final l10n = AppLocalizations.of(context);
  final reason = await showHiveSheet<String>(
    context,
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.reportAd, style: Theme.of(ctx).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(l10n.reportAdQuestion, style: Theme.of(ctx).textTheme.bodySmall),
        const SizedBox(height: 12),
        for (final (value, label) in [
          ('misleading', l10n.reportAdMisleading),
          ('offensive', l10n.reportAdOffensive),
          ('not_interested', l10n.reportAdNotInterested),
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(ctx).pop(value),
          ),
      ],
    ),
  );
  if (reason == null || !context.mounted) return;
  final result = await context.read<AdsCubit>().report(ad, reason);
  if (!context.mounted) return;
  if (result.success) {
    MySnackBar.showInfo(context, l10n.reportAdSent);
  } else {
    MySnackBar.showError(context, result.message);
  }
}

class _HouseCard extends StatelessWidget {
  final BookHivePackage package;
  const _HouseCard({required this.package});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final isAdvertising = package == BookHivePackage.advertising;
    return HiveCard(
      child: Column(
        children: [
          Row(
            children: [
              PackageIcon(package: package, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAdvertising
                          ? l10n.houseAdTitle
                          : l10n.housePremiumTitle,
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isAdvertising ? l10n.houseAdText : l10n.housePremiumText,
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          HiveButton(
            label: isAdvertising ? l10n.houseAdButton : l10n.housePremiumButton,
            variant: HiveButtonVariant.outlined,
            height: 42,
            borderRadius: 12,
            onPressed: () =>
                context.push(AppRoutes.packagePricingPath(package)),
          ),
        ],
      ),
    );
  }
}
