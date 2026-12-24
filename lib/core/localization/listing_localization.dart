import '../../l10n/app_localizations.dart';
import '../models/exchange_proposal_model.dart';
import '../models/listing_model.dart';

String localizedListingCondition(AppLocalizations l10n, String condition) =>
    switch (condition) {
      'New' => l10n.conditionNew,
      'Like new' => l10n.conditionLikeNew,
      'Good' => l10n.conditionGood,
      'Fair' => l10n.conditionFair,
      _ => condition,
    };

String localizedOfferedTitle(
        AppLocalizations l10n, ExchangeProposalModel proposal) =>
    proposal.offeredTitle.isEmpty
        ? l10n.bookNotSpecified
        : proposal.offeredTitle;

String localizedExchangeStatus(AppLocalizations l10n, ExchangeStatus status) =>
    switch (status) {
      ExchangeStatus.pending => l10n.exchangePending,
      ExchangeStatus.accepted => l10n.exchangeAcceptedStatus,
      ExchangeStatus.declined => l10n.exchangeDeclinedStatus,
      ExchangeStatus.cancelled => l10n.exchangeWithdrawnStatus,
    };

String localizedFormat(AppLocalizations l10n, String format) =>
    switch (format) {
      'Paperback' => l10n.formatPaperback,
      'Hardcover' => l10n.formatHardcover,
      _ => format,
    };

/// The price of a sale, or what the reader would like in exchange.
String localizedListingPrice(AppLocalizations l10n, StoreListingModel listing) {
  if (listing.isForSale) return listing.formattedPrice;
  final note = listing.exchangeNote?.trim() ?? '';
  return note.isEmpty ? l10n.openToSwap : note;
}

String localizedListingStatus(AppLocalizations l10n, ListingStatus status) =>
    switch (status) {
      ListingStatus.available => l10n.listingActive,
      ListingStatus.reserved => l10n.listingReserved,
      ListingStatus.sold => l10n.listingSold,
    };

String localizedListingType(AppLocalizations l10n, StoreListingModel listing) =>
    listing.isForSale ? l10n.forSale : l10n.forExchange;
