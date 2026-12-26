import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/listing_localization.dart';
import '../../../../core/models/book_model.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/book_picker_sheet.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../library/logic/library_bloc.dart';
import '../../logic/exchange_cubit.dart';
import '../../logic/store_bloc.dart';

/// A book the reader can offer: one they list, or one from their shelves.
class _Offer {
  final BookModel book;
  final StoreListingModel? listing;
  const _Offer(this.book, [this.listing]);
}

class ProposeExchangeScreen extends StatefulWidget {
  final String listingId;
  const ProposeExchangeScreen({super.key, required this.listingId});

  @override
  State<ProposeExchangeScreen> createState() => _ProposeExchangeScreenState();
}

class _ProposeExchangeScreenState extends State<ProposeExchangeScreen> {
  final _messageCtrl = TextEditingController();
  late final _handoverCtrl = TextEditingController(
    text: context.read<AuthBloc>().state.user?.city ?? '',
  );
  _Offer? _offer;
  String _condition = 'Good';

  @override
  void initState() {
    super.initState();
    _offer = _offers().firstOrNull;
    _condition = _offer?.listing?.condition ?? _condition;
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    _handoverCtrl.dispose();
    super.dispose();
  }

  List<_Offer> _offers() {
    final userId = context.read<AuthBloc>().state.user?.id;
    if (userId == null) return const [];
    final wanted =
        context.read<StoreBloc>().state.findById(widget.listingId)?.bookId;
    final library = context.read<LibraryBloc>().state;
    final offers = <String, _Offer>{
      for (final listing in context
          .read<StoreBloc>()
          .state
          .listingsForUser(userId)
          .where((l) => l.status == ListingStatus.available))
        listing.bookId: _Offer(_bookOf(listing), listing),
    };
    for (final entry in [...library.finished, ...library.reading]) {
      offers.putIfAbsent(entry.book.id, () => _Offer(entry.book));
    }
    offers.remove(wanted);
    return offers.values.toList();
  }

  BookModel _bookOf(StoreListingModel listing) => BookModel(
        id: listing.bookId,
        title: listing.title,
        author: listing.author,
        description: '',
        genre: listing.genre,
        year: 0,
        pages: 0,
        averageRating: 0,
        ratingCount: 0,
        coverUrl: listing.imageUrl,
        coverStartColor: listing.coverStartColor,
        coverEndColor: listing.coverEndColor,
        coverTextColor: listing.coverTextColor,
      );

  Future<void> _choose() async {
    final l10n = AppLocalizations.of(context);
    final offers = _offers();
    final chosen = await showHiveSheet<Object>(
      context,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HiveSheetHeader(title: l10n.chooseBookToOffer),
          for (final offer in offers)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: BookCoverArt.book(
                offer.book,
                width: 38,
                height: 56,
              ),
              title: Text(offer.book.title),
              subtitle: Text(offer.book.author),
              onTap: () => Navigator.of(ctx).pop(offer),
            ),
          const SizedBox(height: 8),
          HiveButton(
            label: l10n.offerAnotherBook,
            variant: HiveButtonVariant.outlined,
            borderRadius: 14,
            onPressed: () => Navigator.of(ctx).pop('other'),
          ),
        ],
      ),
    );
    if (!mounted || chosen == null) return;
    var offer = chosen is _Offer ? chosen : null;
    if (chosen == 'other') {
      final book = await showBookPicker(context, title: l10n.chooseBookToOffer);
      if (book == null || !mounted) return;
      offer = _Offer(book);
    }
    setState(() {
      _offer = offer;
      _condition = offer?.listing?.condition ?? _condition;
    });
  }

  Future<void> _send() async {
    final offer = _offer;
    if (offer == null) {
      MySnackBar.showError(
        context,
        AppLocalizations.of(context).chooseBookToOffer,
      );
      return;
    }
    final result = await context.read<ExchangeCubit>().propose(
          listingId: widget.listingId,
          offeredBookId: offer.book.id,
          offeredListingId: offer.listing?.id,
          condition: _condition,
          format: offer.listing?.format ?? '',
          message: _messageCtrl.text,
          handover: _handoverCtrl.text,
        );
    if (!mounted) return;
    if (result.success) {
      context.pushReplacement(AppRoutes.proposalSentPath(result.data!));
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final listing = context.select(
      (StoreBloc bloc) => bloc.state.findById(widget.listingId),
    );
    if (listing == null) {
      return Scaffold(
        appBar: const HiveAppBar(showBack: true),
        body: Center(child: Text(l10n.listingNotFound)),
      );
    }
    final offer = _offer;
    final owner = listing.sellerFirstName;

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          HivePageTitle(
            title: l10n.proposeExchangeTitle,
            subtitle: l10n.proposeExchangeSubtitle,
          ),
          const SizedBox(height: 14),
          HiveCard(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.youWouldReceive(listing.title),
                      style: text.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    [
                      listing.author,
                      localizedListingCondition(l10n, listing.condition),
                      l10n.ownedBy(listing.sellerName),
                    ].join(' · '),
                    style: text.bodySmall,
                  ),
                  if (listing.exchangeNote?.isNotEmpty ?? false) ...[
                    const SizedBox(height: 6),
                    Text(listing.exchangeNote!, style: text.bodyMedium),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          HiveCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (offer != null) ...[
                  BookCoverArt.book(offer.book, width: 74, height: 106),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer?.book.title ?? l10n.noBookToOffer,
                        style: text.titleMedium,
                      ),
                      if (offer != null) ...[
                        const SizedBox(height: 4),
                        Text(offer.book.author, style: text.bodySmall),
                      ],
                      const SizedBox(height: 10),
                      HiveButton(
                        label: offer == null
                            ? l10n.chooseBook
                            : l10n.chooseAnotherBook,
                        variant: HiveButtonVariant.outlined,
                        height: 42,
                        borderRadius: 12,
                        onPressed: _choose,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (offer != null && offer.listing == null) ...[
            Text(l10n.filterBookCondition, style: text.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final condition in AppGenres.bookConditions)
                  HiveChip(
                    label: localizedListingCondition(l10n, condition),
                    isSelected: _condition == condition,
                    onTap: () => setState(() => _condition = condition),
                  ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          HiveTextField(
            label: l10n.messageTo(owner),
            hint: l10n.exchangeMessageHint,
            controller: _messageCtrl,
            maxLines: 3,
          ),
          const SizedBox(height: 14),
          HiveTextField(
            label: l10n.handoverLabel,
            hint: l10n.handoverHint,
            controller: _handoverCtrl,
          ),
          const SizedBox(height: 12),
          Text(l10n.offerNotFinal(owner), style: text.bodySmall),
          const SizedBox(height: 14),
          MyProgressButton(
            label: l10n.sendProposal,
            borderRadius: 14,
            onPressedAsync: _send,
          ),
        ],
      ),
    );
  }
}
