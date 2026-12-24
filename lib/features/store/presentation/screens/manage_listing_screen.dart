import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/localization/listing_localization.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/media_service.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/photo_picker.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../logic/store_bloc.dart';

class ManageListingScreen extends StatefulWidget {
  final String listingId;
  const ManageListingScreen({super.key, required this.listingId});

  @override
  State<ManageListingScreen> createState() => _ManageListingScreenState();
}

class _ManageListingScreenState extends State<ManageListingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _priceCtrl;
  late final TextEditingController _descCtrl;
  String _condition = '';
  ListingStatus _status = ListingStatus.available;
  PickedPhoto? _photo;
  StoreListingModel? _listing;

  @override
  void initState() {
    super.initState();
    _listing = context.read<StoreBloc>().state.findById(widget.listingId);
    _priceCtrl = TextEditingController(
      text: _listing?.isForSale == true
          ? (_listing?.priceDa?.toString() ?? '')
          : (_listing?.exchangeNote ?? ''),
    );
    _descCtrl = TextEditingController(text: _listing?.description ?? '');
    _condition = _listing?.condition ?? '';
    _status = _listing?.status ?? ListingStatus.available;
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final photo = await pickPhotoOrExplain(context);
    if (photo != null && mounted) setState(() => _photo = photo);
  }

  Future<void> _save() async {
    final listing = _listing;
    if (listing == null || !_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final result = await addAndWait(
      context.read<StoreBloc>(),
      StoreListingUpdated(
        listing.copyWith(
          description: _descCtrl.text.trim(),
          condition: _condition,
          status: _status,
          priceDa: listing.isForSale ? int.parse(_priceCtrl.text.trim()) : null,
          exchangeNote: listing.isForExchange ? _priceCtrl.text.trim() : null,
        ),
        photo: _photo,
      ),
      resultOf: (state) => state.lastResult,
    );
    if (!mounted) return;
    if (result.success) {
      context.read<BookCatalogBloc>().add(const BooksLoadRequested());
      MySnackBar.showSuccess(context, l10n.listingSavedChanges);
      _leave();
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  Future<void> _confirmRemove() async {
    final listing = _listing;
    if (listing == null) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await MyConfirmationDialog.show(
      context,
      title: l10n.removeListingQuestion,
      message: l10n.removeListingWarning,
      highlightText:
          '${listing.title} · ${localizedListingPrice(l10n, listing)}',
      confirmLabel: l10n.removeListing,
    );
    if (!confirmed || !mounted) return;
    final result = await addAndWait(
      context.read<StoreBloc>(),
      StoreListingRemoved(listing),
      resultOf: (state) => state.lastResult,
    );
    if (!mounted) return;
    if (result.success) {
      context.read<BookCatalogBloc>().add(const BooksLoadRequested());
      MySnackBar.showSuccess(context, l10n.listingRemoved);
      _leave();
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  void _leave() =>
      context.canPop() ? context.pop() : context.go(AppRoutes.myStore);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final listing = _listing;
    if (listing == null) {
      return Scaffold(
        appBar: const HiveAppBar(showBack: true),
        body: Center(child: Text(l10n.listingNotFound)),
      );
    }

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            Text(
              l10n.manageListing,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontFamily: AppFonts.serif,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              listing.status == ListingStatus.available
                  ? l10n.listingVisibleToReaders
                  : l10n.listingHiddenFromStore,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            HiveCard(
              child: Row(
                children: [
                  if (_photo == null)
                    BookCoverArt.listing(listing, width: 74, height: 106)
                  else
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        _photo!.bytes,
                        width: 74,
                        height: 106,
                        fit: BoxFit.cover,
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(listing.title,
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(listing.author,
                            style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 6),
                        Text(
                          l10n.listingPriceCondition(
                            localizedListingType(l10n, listing),
                            localizedListingPrice(l10n, listing),
                          ),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          l10n.listingStatusCondition(
                            localizedListingCondition(l10n, _condition),
                            localizedListingStatus(l10n, _status),
                          ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        TextButton.icon(
                          onPressed: _pickPhoto,
                          icon:
                              const Icon(Icons.photo_camera_outlined, size: 18),
                          label: Text(l10n.changeCover),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(l10n.listingInformation,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            HiveTextField(
              label:
                  listing.isForSale ? l10n.sellingPriceDA : l10n.exchangeNote,
              hint: listing.isForSale ? '1500' : l10n.exchangeWishHint,
              controller: _priceCtrl,
              keyboardType:
                  listing.isForSale ? TextInputType.number : TextInputType.text,
              validator: (v) {
                final value = v?.trim() ?? '';
                if (value.isEmpty) return l10n.requiredField;
                return listing.isForSale && (int.tryParse(value) ?? 0) <= 0
                    ? l10n.enterValidPrice
                    : null;
              },
            ),
            const SizedBox(height: 14),
            HiveTextField(
              label: l10n.descriptionLabel,
              hint: l10n.listingDescriptionHint,
              controller: _descCtrl,
              maxLines: 3,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
            ),
            const SizedBox(height: 14),
            Text(l10n.conditionLabel,
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppGenres.bookConditions
                  .map(
                    (c) => HiveChip(
                      label: localizedListingCondition(l10n, c),
                      isSelected: _condition == c,
                      onTap: () => setState(() => _condition = c),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),
            Text(l10n.statusLabel,
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final status in ListingStatus.values)
                  HiveChip(
                    label: localizedListingStatus(l10n, status),
                    isSelected: _status == status,
                    onTap: () => setState(() => _status = status),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            MyProgressButton(
              label: l10n.saveListingChanges,
              borderRadius: 14,
              onPressedAsync: _save,
            ),
            const SizedBox(height: 10),
            HiveButton(
              label: l10n.removeListing,
              variant: HiveButtonVariant.danger,
              borderRadius: 14,
              onPressed: _confirmRemove,
            ),
          ],
        ),
      ),
    );
  }
}
