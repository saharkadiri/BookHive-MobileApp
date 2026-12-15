import '../../l10n/app_localizations.dart';
import '../models/listing_model.dart';

String localizedListingCondition(AppLocalizations l10n, String condition) =>
    switch (condition) {
      'New' => l10n.conditionNew,
      'Like new' => l10n.conditionLikeNew,
      'Good' => l10n.conditionGood,
      'Fair' => l10n.conditionFair,
      _ => condition,
    };

String localizedListingStatus(AppLocalizations l10n, ListingStatus status) =>
    switch (status) {
      ListingStatus.available => l10n.listingActive,
      ListingStatus.reserved => l10n.listingReserved,
      ListingStatus.sold => l10n.listingSold,
    };

String localizedListingType(AppLocalizations l10n, StoreListingModel listing) =>
    listing.isForSale ? l10n.forSale : l10n.forExchange;
