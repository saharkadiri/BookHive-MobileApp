import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/localization/error_localization.dart';
import '../../../../core/models/ad_model.dart';
import '../../../../core/models/package_model.dart';
import '../../../../core/models/return_result.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/card_badge.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../premium/logic/packages_cubit.dart';
import '../../../premium/presentation/screens/packages_screen.dart';
import '../../logic/my_ads_cubit.dart';
import '../widgets/ad_card.dart';

class MyAdsScreen extends StatefulWidget {
  const MyAdsScreen({super.key});

  @override
  State<MyAdsScreen> createState() => _MyAdsScreenState();
}

class _MyAdsScreenState extends State<MyAdsScreen> {
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final packages = context.read<PackagesCubit>();
    final myAds = context.read<MyAdsCubit>();
    await Future.wait([
      packages.load(),
      myAds.load(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final packages = context.watch<PackagesCubit>().state;
    final state = context.watch<MyAdsCubit>().state;
    final ads = state.ads;
    final until = packages.activeUntil(BookHivePackage.advertising);
    final failure = packages.status.isFailure && !packages.isKnown
        ? packages.errorMessage
        : ads == null && state.status.isFailure
            ? state.errorMessage
            : null;

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            HivePageTitle(title: l10n.myAdsTitle, subtitle: l10n.myAdsSubtitle),
            const SizedBox(height: 16),
            if (failure != null)
              HiveEmptyState(
                title: l10n.couldNotLoad,
                subtitle: localizedError(l10n, failure),
                primaryLabel: l10n.retry,
                onPrimaryTap: _refresh,
              )
            else if (!packages.isKnown || ads == null)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              if (until == null)
                const _PackageNeeded()
              else ...[
                Text(
                  l10n.adsLiveCount(state.liveCount, AdModel.maxLive),
                  style: text.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.packageActiveUntil(fullDate(context, until)),
                  style: text.bodySmall,
                ),
                const SizedBox(height: 12),
                HiveButton(
                  label: l10n.createAd,
                  leadingIcon: Icons.add_rounded,
                  height: 46,
                  borderRadius: 14,
                  onPressed: state.isFull
                      ? null
                      : () => context.push(AppRoutes.createAd),
                ),
                if (state.isFull) ...[
                  const SizedBox(height: 8),
                  Text(l10n.adsFull, style: text.bodySmall),
                ],
                if (ads.isEmpty)
                  HiveEmptyState(
                    title: l10n.noAdsTitle,
                    subtitle: l10n.noAdsText,
                    isHappy: true,
                  ),
              ],
              const SizedBox(height: 16),
              for (final ad in ads)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _MyAd(
                    key: ValueKey(ad.id),
                    ad: ad,
                    canPublish: until != null,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PackageNeeded extends StatelessWidget {
  const _PackageNeeded();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return HiveCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PackageIcon(package: BookHivePackage.advertising, size: 44),
          const SizedBox(height: 12),
          Text(l10n.adsPackageNeededTitle, style: text.titleLarge),
          const SizedBox(height: 6),
          Text(l10n.adsPackageNeededText, style: text.bodyMedium),
          const SizedBox(height: 14),
          HiveButton(
            label: l10n.houseAdButton,
            borderRadius: 14,
            onPressed: () => context.push(
              AppRoutes.packagePricingPath(BookHivePackage.advertising),
            ),
          ),
        ],
      ),
    );
  }
}

class _MyAd extends StatelessWidget {
  final AdModel ad;
  final bool canPublish;
  const _MyAd({super.key, required this.ad, required this.canPublish});

  Future<void> _apply(
    BuildContext context,
    Future<ReturnResult<void>> action,
    String done,
  ) async {
    final result = await action;
    if (!context.mounted) return;
    result.success
        ? MySnackBar.showSuccess(context, done)
        : MySnackBar.showError(context, result.message);
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await MyConfirmationDialog.show(
      context,
      title: l10n.deleteAdQuestion,
      message: l10n.deleteAdWarning,
      highlightText: ad.title,
      confirmLabel: l10n.deleteAd,
    );
    if (!confirmed || !context.mounted) return;
    await _apply(
      context,
      context.read<MyAdsCubit>().delete(ad),
      l10n.adDeleted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<MyAdsCubit>();
    final (icon, label, help) = switch (ad.status) {
      AdStatus.live => (
          Icons.check_circle_outline_rounded,
          l10n.adStatusLive,
          null
        ),
      AdStatus.paused => (
          Icons.pause_circle_outline_rounded,
          l10n.adStatusPaused,
          null
        ),
      AdStatus.ended => (
          Icons.schedule_rounded,
          l10n.adStatusEnded,
          l10n.adStatusEndedHelp
        ),
      AdStatus.unavailable => (
          Icons.menu_book_outlined,
          l10n.adStatusUnavailable,
          l10n.adStatusUnavailableHelp
        ),
      AdStatus.blocked => (
          Icons.block_rounded,
          l10n.adStatusBlocked,
          l10n.adStatusBlockedHelp
        ),
    };

    return AdCard(
      ad: ad,
      menu: PopupMenuButton<void>(
        tooltip: l10n.adOptions,
        icon: Icon(Icons.more_vert_rounded, color: context.textSecondary),
        itemBuilder: (_) => [
          if (canPublish)
            PopupMenuItem(
              onTap: () => context.push(AppRoutes.editAdPath(ad.id)),
              child: Text(l10n.editLabel),
            ),
          if (ad.isPaused && canPublish && ad.status != AdStatus.blocked)
            PopupMenuItem(
              onTap: () => _apply(
                context,
                cubit.setPaused(ad, isPaused: false),
                l10n.adResumed,
              ),
              child: Text(l10n.resumeAd),
            ),
          if (!ad.isPaused && ad.status != AdStatus.blocked)
            PopupMenuItem(
              onTap: () => _apply(
                context,
                cubit.setPaused(ad, isPaused: true),
                l10n.adPaused,
              ),
              child: Text(l10n.pauseAd),
            ),
          PopupMenuItem(
            onTap: () => _delete(context),
            child: Text(
              l10n.deleteLabel,
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardBadge(
            label: label,
            icon: icon,
            isWarm: ad.status == AdStatus.live,
          ),
          if (help != null) ...[
            const SizedBox(height: 6),
            Text(help, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
