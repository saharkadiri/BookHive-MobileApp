import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/localization/error_localization.dart';
import '../../../../core/models/package_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/packages_cubit.dart';
import '../package_texts.dart';
import 'packages_screen.dart';

class PackagePricingScreen extends StatefulWidget {
  final BookHivePackage package;
  const PackagePricingScreen({super.key, required this.package});

  @override
  State<PackagePricingScreen> createState() => _PackagePricingScreenState();
}

class _PackagePricingScreenState extends State<PackagePricingScreen> {
  int _months = 1;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<PackagesCubit>();
    if (cubit.state.prices.isEmpty) cubit.load();
  }

  Future<void> _order(PackagePrice price) async {
    final l10n = AppLocalizations.of(context);
    final result = await context.read<PackagesCubit>().order(price);
    if (!mounted) return;
    if (result.success) {
      MySnackBar.showSuccess(context, l10n.orderSent);
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  Future<void> _cancel(PackageOrder order) async {
    final l10n = AppLocalizations.of(context);
    final result = await context.read<PackagesCubit>().cancel(order);
    if (!mounted) return;
    if (result.success) {
      MySnackBar.showSuccess(context, l10n.orderCancelled);
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final package = widget.package;
    final state = context.watch<PackagesCubit>().state;
    final prices = state.pricesOf(package);
    final selected = prices.where((p) => p.months == _months).firstOrNull;
    final monthly = prices.where((p) => p.months == 1).firstOrNull?.totalDzd;
    final pending = state.pendingOrder(package);
    final running = state.runningOrder(package);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.packages),
        ),
      ),
      bottomNavigationBar: selected == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${packageDuration(l10n, _months)} · ${package.title(l10n)}',
                            style: text.bodyMedium,
                          ),
                        ),
                        Text(
                          l10n.priceTotal(groupThousands(selected.totalDzd)),
                          style: text.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (pending != null)
                      MyProgressButton(
                        label: l10n.cancelOrder,
                        variant: HiveButtonVariant.outlined,
                        onPressedAsync: () => _cancel(pending),
                      )
                    else
                      MyProgressButton(
                        label: running == null
                            ? l10n.orderPackage
                            : l10n.extendPackage,
                        onPressedAsync: () => _order(selected),
                      ),
                  ],
                ),
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          Row(
            children: [
              PackageIcon(package: package, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  package.title(l10n),
                  style: text.headlineLarge
                      ?.copyWith(fontFamily: AppFonts.rounded),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(package.tagline(l10n), style: text.bodyMedium),
          if (package.details(l10n) case final details?) ...[
            const SizedBox(height: 8),
            Text(
              details,
              style: text.bodyMedium?.copyWith(color: context.textSecondary),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.chooseDuration,
                  style: text.headlineSmall
                      ?.copyWith(fontFamily: AppFonts.rounded),
                ),
              ),
              Text('DZD', style: text.bodySmall),
            ],
          ),
          const SizedBox(height: 6),
          Text(l10n.durationHelp, style: text.bodySmall),
          const SizedBox(height: 12),
          if (prices.isEmpty)
            state.status.isFailure
                ? HiveEmptyState(
                    title: l10n.couldNotLoad,
                    subtitle: localizedError(l10n, state.errorMessage ?? ''),
                    primaryLabel: l10n.retry,
                    onPrimaryTap: () => context.read<PackagesCubit>().load(),
                  )
                : const Center(child: CircularProgressIndicator()),
          for (final price in prices)
            _PriceTile(
              price: price,
              monthlyPrice: monthly ?? 0,
              isSelected: price.months == _months,
              onTap: () => setState(() => _months = price.months),
            ),
          const SizedBox(height: 6),
          HiveCard(
            color: context.surfaceAltColor,
            child: Text(
              running != null
                  ? l10n.packageActiveUntil(fullDate(context, running.endsAt!))
                  : pending != null
                      ? l10n.orderPendingHelp
                      : l10n.paymentHelp,
              style: text.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceTile extends StatelessWidget {
  final PackagePrice price;
  final int monthlyPrice;
  final bool isSelected;
  final VoidCallback onTap;
  const _PriceTile({
    required this.price,
    required this.monthlyPrice,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(16);
    final discount = price.discountAgainst(monthlyPrice);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        selected: isSelected,
        button: true,
        child: Material(
          color: isSelected ? context.surfaceAltColor : context.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: isSelected ? AppColors.honey : context.borderColor,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
              child: Row(
                children: [
                  Icon(
                    isSelected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: isSelected ? AppColors.honey : context.textSecondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          packageDuration(l10n, price.months),
                          style: text.titleMedium,
                        ),
                        if (isSelected || discount > 0)
                          Text(
                            discount > 0
                                ? l10n.percentOff(discount)
                                : l10n.selectedLabel,
                            style: text.titleSmall
                                ?.copyWith(color: context.accentText),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        l10n.priceTotal(groupThousands(price.totalDzd)),
                        style: text.titleMedium,
                      ),
                      Text(
                        l10n.pricePerMonth(groupThousands(price.monthlyDzd)),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
