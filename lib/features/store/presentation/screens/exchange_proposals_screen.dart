import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/localization/listing_localization.dart';
import '../../../../core/localization/error_localization.dart';
import '../../../../core/models/exchange_proposal_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../logic/exchange_cubit.dart';
import '../../logic/store_bloc.dart';

class ExchangeProposalsScreen extends StatefulWidget {
  /// Null opens the side that has something to see.
  final bool? showSent;
  const ExchangeProposalsScreen({super.key, this.showSent});

  @override
  State<ExchangeProposalsScreen> createState() =>
      _ExchangeProposalsScreenState();
}

class _ExchangeProposalsScreenState extends State<ExchangeProposalsScreen> {
  late bool? _showSent = widget.showSent;

  @override
  void initState() {
    super.initState();
    context.read<ExchangeCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<ExchangeCubit>().state;
    final userId = context.select((AuthBloc bloc) => bloc.state.user?.id ?? '');
    final received = state.received(userId);
    final sent = state.sent(userId);
    final showSent = _showSent ?? (received.isEmpty && sent.isNotEmpty);
    final proposals = showSent ? sent : received;

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: RefreshIndicator(
        onRefresh: () => context.read<ExchangeCubit>().load(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            HivePageTitle(
              title: l10n.exchangeProposalsTitle,
              subtitle: showSent
                  ? l10n
                      .outgoingProposals(sent.where((p) => p.isPending).length)
                  : l10n.offersFromReaders,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                HiveChip(
                  label: l10n.receivedTab(received.length),
                  isSelected: !showSent,
                  onTap: () => setState(() => _showSent = false),
                ),
                HiveChip(
                  label: l10n.sentTab(sent.length),
                  isSelected: showSent,
                  onTap: () => setState(() => _showSent = true),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (proposals.isEmpty && state.status.isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (proposals.isEmpty)
              HiveEmptyState(
                title: l10n.noProposalsTitle,
                subtitle: state.status.isFailure
                    ? localizedError(l10n, state.errorMessage ?? '')
                    : l10n.noProposalsSubtitle,
                primaryLabel: l10n.addExchangeProposal,
                onPrimaryTap: () => context.push(AppRoutes.addExchangeListing),
                secondaryLabel: l10n.browseExchangeBooks,
                onSecondaryTap: () {
                  context
                      .read<StoreBloc>()
                      .add(const StoreFilterChanged('For exchange'));
                  context.go(AppRoutes.store);
                },
              ),
            for (final proposal in proposals)
              _ProposalTile(proposal: proposal, isSent: showSent),
          ],
        ),
      ),
    );
  }
}

class _ProposalTile extends StatelessWidget {
  final ExchangeProposalModel proposal;
  final bool isSent;
  const _ProposalTile({required this.proposal, required this.isSent});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: HiveCard(
        onTap: () => context.push(AppRoutes.exchangeProposalPath(proposal.id)),
        child: Row(
          children: [
            BookCoverArt.offered(proposal,
                width: 46, height: 68, borderRadius: 6),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.swap_horiz_rounded, size: 20),
            ),
            BookCoverArt.book(proposal.wantedBook,
                width: 46, height: 68, borderRadius: 6),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSent
                        ? l10n.youOfferedFor(
                            localizedOfferedTitle(l10n, proposal),
                            proposal.wantedBook.title,
                          )
                        : l10n.readerOfferedFor(
                            proposal.proposerName,
                            localizedOfferedTitle(l10n, proposal),
                            proposal.wantedBook.title,
                          ),
                    style: text.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${localizedExchangeStatus(l10n, proposal.status)} · ${relativeDate(context, proposal.createdAt)}',
                    style: text.bodySmall?.copyWith(color: context.accentText),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
