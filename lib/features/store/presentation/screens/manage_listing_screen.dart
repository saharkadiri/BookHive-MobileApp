import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/my_confirmation_dialog.dart';
import '../../../../core/widgets/my_progress_button.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../logic/store_bloc.dart';

/// Manage listing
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
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_listing == null || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final updated = _listing!.copyWith(
      description: _descCtrl.text.trim(),
      condition: _condition,
      priceDa: _listing!.isForSale
          ? int.tryParse(_priceCtrl.text.trim())
          : _listing!.priceDa,
      exchangeNote: _listing!.isForExchange ? _priceCtrl.text.trim() : null,
    );
    final storeBloc = context.read<StoreBloc>();
    final previousResult = storeBloc.state.lastResult;
    storeBloc.add(StoreListingUpdated(updated));
    final resultState = await storeBloc.stream.firstWhere(
      (state) =>
          !state.status.isLoading &&
          state.lastResult != null &&
          !identical(state.lastResult, previousResult),
    );
    if (!mounted) return;
    if (resultState.lastResult?.success == true) {
      MySnackBar.showSuccess(context, resultState.lastResult!.message);
      context.pop();
    } else {
      MySnackBar.showError(
        context,
        resultState.lastResult?.message ?? 'Could not save listing changes.',
      );
    }
  }

  Future<void> _confirmRemove() async {
    if (_listing == null) return;
    final confirmed = await MyConfirmationDialog.show(
      context,
      title: 'Remove listing?',
      message:
          'This removes your listing from the BookHive Store. Readers will no longer see it.',
      highlightText: '${_listing!.title} · ${_listing!.formattedPrice}',
      confirmLabel: 'Remove listing',
    );
    if (confirmed && mounted) {
      final storeBloc = context.read<StoreBloc>();
      final previousResult = storeBloc.state.lastResult;
      storeBloc.add(StoreListingRemoved(_listing!.id));
      final resultState = await storeBloc.stream.firstWhere(
        (state) =>
            !state.status.isLoading &&
            state.lastResult != null &&
            !identical(state.lastResult, previousResult),
      );
      if (!mounted) return;
      if (resultState.lastResult?.success == true) {
        MySnackBar.showSuccess(context, resultState.lastResult!.message);
        context.pop();
      } else {
        MySnackBar.showError(
          context,
          resultState.lastResult?.message ?? 'Could not remove listing.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final listing = _listing;
    if (listing == null) {
      return const Scaffold(
        appBar: HiveAppBar(showBack: true),
        body: Center(child: Text('Listing not found.')),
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
              'Manage listing',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontFamily: 'Georgia',
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              'Your listing is visible to readers.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            HiveCard(
              child: Row(
                children: [
                  BookCoverArt(
                    title: listing.title,
                    author: listing.author,
                    startColor: listing.coverStartColor,
                    endColor: listing.coverEndColor,
                    textColor: listing.coverTextColor,
                    width: 62,
                    height: 90,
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
                          '${listing.isForSale ? 'For sale' : 'For exchange'} · ${listing.formattedPrice}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          '$_condition · Active listing',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text('Listing information',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            HiveTextField(
              label: listing.isForSale ? 'Selling price (DA)' : 'Exchange note',
              hint: listing.isForSale ? '1500' : 'Looking for fantasy',
              controller: _priceCtrl,
              keyboardType:
                  listing.isForSale ? TextInputType.number : TextInputType.text,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required field' : null,
            ),
            const SizedBox(height: 14),
            HiveTextField(
              label: 'Description',
              hint: 'Clean pages and light wear...',
              controller: _descCtrl,
              maxLines: 3,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required field' : null,
            ),
            const SizedBox(height: 14),
            Text('Condition', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppGenres.bookConditions
                  .map(
                    (c) => HiveChip(
                      label: c,
                      isSelected: _condition == c,
                      onTap: () => setState(() => _condition = c),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 24),
            BlocBuilder<StoreBloc, StoreState>(
              builder: (context, storeState) => MyProgressButton(
                label: 'Save listing changes',
                borderRadius: 14,
                isLoading: storeState.status.isLoading,
                onPressed: _save,
              ),
            ),
            const SizedBox(height: 10),
            HiveButton(
              label: 'Remove listing',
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
