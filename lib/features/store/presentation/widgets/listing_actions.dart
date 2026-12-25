import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/localization/listing_localization.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../logic/store_bloc.dart';

/// Asks first. Returns true when the listing was removed.
Future<bool> confirmRemoveListing(
  BuildContext context,
  StoreListingModel listing,
) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await MyConfirmationDialog.show(
    context,
    title: l10n.removeListingQuestion,
    message: l10n.removeListingWarning,
    highlightText: '${listing.title} · ${localizedListingPrice(l10n, listing)}',
    confirmLabel: l10n.removeListing,
  );
  if (!confirmed || !context.mounted) return false;
  final result = await addAndWait(
    context.read<StoreBloc>(),
    StoreListingRemoved(listing),
    resultOf: (state) => state.lastResult,
  );
  if (!context.mounted) return result.success;
  if (result.success) {
    context.read<BookCatalogBloc>().add(const BooksLoadRequested());
    MySnackBar.showSuccess(context, l10n.listingRemoved);
  } else {
    MySnackBar.showError(context, result.message);
  }
  return result.success;
}
