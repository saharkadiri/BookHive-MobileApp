import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/localization/listing_localization.dart';
import '../../../../core/models/book_model.dart';
import '../../../../core/models/exchange_proposal_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../profile/presentation/widgets/seller_review_sheet.dart';
import '../../logic/exchange_cubit.dart';
import '../../logic/store_bloc.dart';

/// One offer, seen by either reader.
class ExchangeProposalScreen extends StatefulWidget {
  final String proposalId;
  const ExchangeProposalScreen({super.key, required this.proposalId});

  @override
  State<ExchangeProposalScreen> createState() => _ExchangeProposalScreenState();
}

class _ExchangeProposalScreenState extends State<ExchangeProposalScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ExchangeCubit>().load();
  }

  Future<void> _respond(ExchangeProposalModel proposal, bool accept) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await MyConfirmationDialog.show(
      context,
      title: accept ? l10n.acceptSwapQuestion : l10n.declineSwapQuestion,
      message: accept ? l10n.acceptSwapHelp : l10n.declineSwapHelp,
      highlightText:
          '${localizedOfferedTitle(l10n, proposal)}  ↔  ${proposal.wantedBook.title}',
      confirmLabel: accept ? l10n.acceptSwap : l10n.declineSwap,
      isDestructive: !accept,
    );
    if (!confirmed || !mounted) return;
    final result = await context
        .read<ExchangeCubit>()
        .respond(proposal.id, accept: accept);
    if (!mounted) return;
    if (result.success) {
      // Accepting reserves the books that are listed.
      context.read<StoreBloc>().add(const StoreLoadRequested());
      MySnackBar.showSuccess(
        context,
        accept ? l10n.swapAccepted : l10n.swapDeclined,
      );
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  Future<void> _withdraw(ExchangeProposalModel proposal) async {
    final l10n = AppLocalizations.of(context);
    final result = await context.read<ExchangeCubit>().withdraw(proposal.id);
    if (!mounted) return;
    if (result.success) {
      MySnackBar.showSuccess(context, l10n.offerWithdrawn);
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final state = context.watch<ExchangeCubit>().state;
    final proposal = state.findById(widget.proposalId);
    final userId = context.select((AuthBloc bloc) => bloc.state.user?.id);

    if (proposal == null) {
      return Scaffold(
        appBar: const HiveAppBar(showBack: true),
        body: Center(
          child: state.status.isLoading
              ? const CircularProgressIndicator()
              : Text(l10n.proposalNotFound),
        ),
      );
    }

    final isOwner = proposal.ownerId == userId;
    final otherId = isOwner ? proposal.proposerId : proposal.ownerId;
    final otherName = isOwner ? proposal.proposerName : proposal.ownerName;
    final otherFirst = otherName.split(' ').first;
    final offered = (
      book: proposal.offeredBook,
      cover: BookCoverArt.offered(proposal, width: 74, height: 106),
      title: localizedOfferedTitle(l10n, proposal),
      condition: proposal.offeredCondition,
      format: proposal.offeredFormat,
    );
    final wanted = (
      book: proposal.wantedBook,
      cover: BookCoverArt.book(proposal.wantedBook, width: 74, height: 106),
      title: proposal.wantedBook.title,
      condition: proposal.wantedCondition,
      format: proposal.wantedFormat,
    );
    final (gets, gives) = isOwner ? (offered, wanted) : (wanted, offered);

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          HivePageTitle(title: l10n.exchangeProposalTitle),
          const SizedBox(height: 14),
          InkWell(
            onTap: () => context.push(AppRoutes.userInfoPath(otherId)),
            child: Row(
              children: [
                HexAvatar(initials: initialsOf(otherName), size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(otherName, style: text.titleMedium),
                      Text(
                        '${isOwner ? l10n.proposedExchange : l10n.receivedYourOffer} · ${relativeDate(context, proposal.createdAt)}',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          HiveCard(
            child: Column(
              children: [
                _bookRow(l10n.youReceiveFrom(otherFirst), gets),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Icon(Icons.swap_vert_rounded,
                            color: context.accentText),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                ),
                _bookRow(l10n.youGiveYourCopy, gives),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.exchangeDetailsTitle,
            style: text.titleLarge?.copyWith(fontFamily: AppFonts.serif),
          ),
          const SizedBox(height: 10),
          _detail(Icons.sync_alt_rounded, l10n.bookForBook),
          _detail(
            Icons.place_outlined,
            proposal.handover.isEmpty
                ? l10n.arrangeHandover
                : proposal.handover,
          ),
          if (proposal.message.isNotEmpty) ...[
            const SizedBox(height: 8),
            HiveCard(
              color: context.surfaceAltColor,
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isOwner ? l10n.noteFrom(otherFirst) : l10n.yourNote,
                      style:
                          text.labelSmall?.copyWith(color: context.textPrimary),
                    ),
                    const SizedBox(height: 6),
                    Text('“${proposal.message}”', style: text.bodyMedium),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          ..._actions(proposal, isOwner, otherId, otherFirst),
        ],
      ),
    );
  }

  List<Widget> _actions(
    ExchangeProposalModel proposal,
    bool isOwner,
    String otherId,
    String otherFirst,
  ) {
    final l10n = AppLocalizations.of(context);
    if (proposal.isPending && isOwner) {
      return [
        MyProgressButton(
          label: l10n.acceptSwap,
          borderRadius: 14,
          onPressedAsync: () => _respond(proposal, true),
        ),
        const SizedBox(height: 10),
        MyProgressButton(
          label: l10n.declineSwap,
          variant: HiveButtonVariant.outlined,
          borderRadius: 14,
          onPressedAsync: () => _respond(proposal, false),
        ),
      ];
    }
    if (proposal.isPending) {
      return [
        _statusCard(l10n.awaitingReply(otherFirst), l10n.bookStaysYours),
        const SizedBox(height: 10),
        MyProgressButton(
          label: l10n.withdrawOffer,
          variant: HiveButtonVariant.outlined,
          borderRadius: 14,
          onPressedAsync: () => _withdraw(proposal),
        ),
      ];
    }
    if (proposal.status == ExchangeStatus.accepted) {
      return [
        _statusCard(l10n.swapAccepted, l10n.contactOutsideApp),
        const SizedBox(height: 10),
        _ContactCard(proposalId: proposal.id, name: otherFirst),
        const SizedBox(height: 10),
        HiveButton(
          label: l10n.reviewReader(otherFirst),
          variant: HiveButtonVariant.outlined,
          borderRadius: 14,
          onPressed: () => showSellerReviewSheet(context,
              sellerId: otherId, name: otherFirst),
        ),
      ];
    }
    return [
      _statusCard(localizedExchangeStatus(l10n, proposal.status), null),
    ];
  }

  Widget _statusCard(String title, String? subtitle) => HiveCard(
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
      );

  Widget _detail(IconData icon, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: context.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
            ),
          ],
        ),
      );

  Widget _bookRow(
    String eyebrow,
    ({
      BookModel? book,
      BookCoverArt cover,
      String title,
      String condition,
      String format,
    }) side,
  ) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final (:book, :cover, :title, :condition, :format) = side;
    final details = [
      if (book != null) book.author,
      if (format.isNotEmpty) localizedFormat(l10n, format),
    ].join(' · ');
    return InkWell(
      onTap: book == null
          ? null
          : () => context.push(AppRoutes.bookDetailsPath(book.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          cover,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow.toUpperCase(),
                  style: text.labelSmall?.copyWith(color: context.accentText),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: text.titleLarge?.copyWith(fontFamily: AppFonts.serif),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(details, style: text.bodySmall),
                ],
                if (condition.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: context.surfaceAltColor,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      localizedListingCondition(l10n, condition),
                      style: text.titleSmall,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The other reader's number, available once the swap is accepted.
class _ContactCard extends StatefulWidget {
  final String proposalId;
  final String name;
  const _ContactCard({required this.proposalId, required this.name});

  @override
  State<_ContactCard> createState() => _ContactCardState();
}

class _ContactCardState extends State<_ContactCard> {
  late final _phone = context.read<ExchangeCubit>().contact(widget.proposalId);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<String?>(
      future: _phone,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LinearProgressIndicator(minHeight: 2);
        }
        final phone = snapshot.data ?? '';
        if (phone.isEmpty) return Text(l10n.noPhoneShared(widget.name));
        return HiveButton(
          label: leftToRight(phone),
          leadingIcon: Icons.copy_rounded,
          borderRadius: 14,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: phone));
            if (context.mounted) {
              MySnackBar.showSuccess(
                  context, l10n.phoneCopied(leftToRight(phone)));
            }
          },
        );
      },
    );
  }
}
