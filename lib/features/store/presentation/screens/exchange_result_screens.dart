import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/listing_localization.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/exchange_cubit.dart';
import '../../logic/store_bloc.dart';

void _browseExchanges(BuildContext context) {
  context.read<StoreBloc>().add(const StoreFilterChanged('For exchange'));
  context.go(AppRoutes.store);
}

/// Shown after a book was published for exchange.
class ExchangePublishedScreen extends StatelessWidget {
  final String listingId;
  const ExchangePublishedScreen({super.key, required this.listingId});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final listing = context.select(
      (StoreBloc bloc) => bloc.state.findById(listingId),
    );
    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          HivePageTitle(
            title: l10n.proposalPublishedTitle,
            subtitle: l10n.nextChapterStarts,
          ),
          HiveEmptyState(
            isHappy: true,
            title: l10n.exchangeIsLive,
            subtitle: [
              if (listing != null)
                '${listing.title} · ${localizedListingCondition(l10n, listing.condition)}',
              l10n.readersCanPropose,
            ].join('\n'),
            primaryLabel: l10n.goToMyStore,
            onPrimaryTap: () => context.pushReplacement(AppRoutes.myStore),
            secondaryLabel: l10n.addAnotherExchange,
            onSecondaryTap: () =>
                context.pushReplacement(AppRoutes.addExchangeListing),
          ),
        ],
      ),
    );
  }
}

/// Shown after an offer was sent to another reader.
class ProposalSentScreen extends StatelessWidget {
  final String proposalId;
  const ProposalSentScreen({super.key, required this.proposalId});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final proposal = context.select(
      (ExchangeCubit cubit) => cubit.state.findById(proposalId),
    );
    final owner = proposal?.ownerName.split(' ').first ?? '';
    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          HivePageTitle(
            title: l10n.proposalSentTitle,
            subtitle: l10n.followOfferInStore,
          ),
          HiveEmptyState(
            isHappy: true,
            title: l10n.offerOnItsWay,
            subtitle: proposal == null
                ? ''
                : l10n.offerOnItsWayHelp(
                    owner,
                    localizedOfferedTitle(l10n, proposal),
                    proposal.wantedBook.title,
                  ),
            details: proposal == null
                ? null
                : HiveCard(
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.awaitingReply(owner),
                              style: text.titleMedium),
                          const SizedBox(height: 4),
                          Text(l10n.bookStaysYours, style: text.bodySmall),
                        ],
                      ),
                    ),
                  ),
            primaryLabel: l10n.viewExchangeProposals,
            onPrimaryTap: () =>
                context.pushReplacement(AppRoutes.sentProposals),
            secondaryLabel: l10n.keepBrowsing,
            onSecondaryTap: () => _browseExchanges(context),
          ),
        ],
      ),
    );
  }
}
