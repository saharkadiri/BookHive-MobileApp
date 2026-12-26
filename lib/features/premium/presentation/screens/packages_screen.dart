import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/models/ad_model.dart';
import '../../../../core/models/package_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bookhive_artwork.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../ads/logic/my_ads_cubit.dart';
import '../../logic/packages_cubit.dart';
import '../package_texts.dart';

class PackagesScreen extends StatefulWidget {
  final bool isWelcome;
  const PackagesScreen({super.key, this.isWelcome = false});

  @override
  State<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends State<PackagesScreen> {
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() => context.read<PackagesCubit>().load();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final state = context.watch<PackagesCubit>().state;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        leading: widget.isWelcome
            ? null
            : IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.home),
              ),
        title: const BookHiveBrandMark(),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            if (widget.isWelcome) ...[
              Text(l10n.packagesWelcome, style: text.labelSmall),
              const SizedBox(height: 8),
            ],
            Text(
              l10n.packagesTitle,
              style: text.headlineLarge,
            ),
            const SizedBox(height: 10),
            Text(
              l10n.packagesSubtitle,
              style: text.bodyMedium?.copyWith(color: context.textSecondary),
            ),
            const SizedBox(height: 22),
            Text(
              l10n.choosePackage,
              style: text.headlineSmall,
            ),
            const SizedBox(height: 12),
            for (final package in BookHivePackage.values)
              _PackageCard(
                package: package,
                activeUntil: state.activeUntil(package),
                pending: state.pendingOrder(package),
              ),
            if (widget.isWelcome) ...[
              const SizedBox(height: 8),
              HiveButton(
                label: l10n.continueFree,
                variant: HiveButtonVariant.outlined,
                onPressed: () => context.go(AppRoutes.home),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PackageCard extends StatelessWidget {
  final BookHivePackage package;
  final DateTime? activeUntil;
  final PackageOrder? pending;
  const _PackageCard({required this.package, this.activeUntil, this.pending});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final isHighlighted = package == BookHivePackage.plus;
    final radius = BorderRadius.circular(18);
    final status = activeUntil != null
        ? l10n.packageActiveUntil(fullDate(context, activeUntil!))
        : pending != null
            ? l10n.packagePending
            : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: context.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: isHighlighted ? AppColors.honey : context.borderColor,
            width: isHighlighted ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () => context.push(AppRoutes.packagePricingPath(package)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PackageIcon(package: package),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        package.title(l10n),
                        style: text.headlineSmall,
                      ),
                    ),
                    const Icon(Icons.arrow_forward_rounded),
                  ],
                ),
                const SizedBox(height: 10),
                Text(package.tagline(l10n), style: text.bodyMedium),
                if (package.details(l10n) case final details?) ...[
                  const SizedBox(height: 6),
                  Text(
                    details,
                    style:
                        text.bodyMedium?.copyWith(color: context.textSecondary),
                  ),
                ],
                if (status != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    status,
                    style: text.titleSmall?.copyWith(color: context.accentText),
                  ),
                ],
                if (activeUntil != null) _ActiveNow(package: package),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveNow extends StatelessWidget {
  final BookHivePackage package;
  const _ActiveNow({required this.package});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ads = context.watch<MyAdsCubit>().state;
    final (effect, button, route) = switch (package) {
      BookHivePackage.basic => (l10n.packageBasicNow, null, null),
      BookHivePackage.plus => (
          l10n.packagePlusNow,
          l10n.viewMyStore,
          AppRoutes.myStore
        ),
      BookHivePackage.advertising => (
          ads.ads == null
              ? null
              : l10n.adsLiveCount(ads.liveCount, AdModel.maxLive),
          l10n.myAdsTitle,
          AppRoutes.myAds
        ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (effect != null) ...[
          const SizedBox(height: 2),
          Text(effect, style: Theme.of(context).textTheme.bodyMedium),
        ],
        if (route != null) ...[
          const SizedBox(height: 10),
          HiveButton(
            label: button!,
            variant: HiveButtonVariant.outlined,
            height: 42,
            borderRadius: 12,
            onPressed: () => context.push(route),
          ),
        ],
      ],
    );
  }
}

class PackageIcon extends StatelessWidget {
  final BookHivePackage package;
  final double size;
  const PackageIcon({super.key, required this.package, this.size = 36});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: context.surfaceAltColor,
          borderRadius: BorderRadius.circular(size * 0.28),
        ),
        child: Icon(package.icon, size: size * 0.56, color: context.accentText),
      );
}
