import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/listing_localization.dart';
import '../../../../core/models/ad_model.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/media_service.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/photo_picker.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../store/logic/store_bloc.dart';
import '../../logic/my_ads_cubit.dart';
import '../widgets/ad_card.dart';

class AdFormScreen extends StatefulWidget {
  final String? adId;
  const AdFormScreen({super.key, this.adId});

  @override
  State<AdFormScreen> createState() => _AdFormScreenState();
}

class _AdFormScreenState extends State<AdFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();

  AdModel? _ad;
  AdTarget _opens = AdTarget.listing;
  String? _listingId;
  bool _keepsImage = false;
  PickedPhoto? _photo;

  @override
  void initState() {
    super.initState();
    final id = widget.adId;
    if (id == null) return;
    final ads = context.read<MyAdsCubit>();
    final ad = ads.state.findById(id);
    ad == null ? ads.load() : _fill(ad);
  }

  void _fill(AdModel ad) {
    _ad = ad;
    _titleCtrl.text = ad.title;
    _bodyCtrl.text = ad.body;
    _opens = ad.opens;
    _listingId = ad.listingId;
    _keepsImage = ad.imagePath != null;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  bool get _hasOwnPhoto => _photo != null || _keepsImage;

  Future<void> _pickPhoto() async {
    final photo = await pickPhotoOrExplain(context);
    if (photo != null && mounted) setState(() => _photo = photo);
  }

  Future<void> _publish() async {
    final l10n = AppLocalizations.of(context);
    final problem = !_formKey.currentState!.validate()
        ? l10n.checkHighlightedFields
        : _opens == AdTarget.listing && _listingId == null
            ? l10n.adChooseListing
            : _opens == AdTarget.store && !_hasOwnPhoto
                ? l10n.adStoreNeedsPhoto
                : null;
    if (problem != null) {
      MySnackBar.showError(context, problem);
      return;
    }
    final result = await context.read<MyAdsCubit>().save(
          previous: _ad,
          title: _titleCtrl.text,
          body: _bodyCtrl.text,
          opens: _opens,
          listingId: _listingId,
          imagePath: _keepsImage ? _ad?.imagePath : null,
          photo: _photo,
        );
    if (!mounted) return;
    if (!result.success) {
      MySnackBar.showError(context, result.message);
      return;
    }
    MySnackBar.showSuccess(
      context,
      _ad == null ? l10n.adPublished : l10n.adSaved,
    );
    context.canPop() ? context.pop() : context.go(AppRoutes.myAds);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final userId = context.select((AuthBloc bloc) => bloc.state.user?.id);
    final store = context.watch<StoreBloc>().state;
    final myAds = context.watch<MyAdsCubit>().state;
    if (widget.adId case final id? when _ad == null) {
      final ad = myAds.findById(id);
      if (ad == null) {
        return Scaffold(
          appBar: const HiveAppBar(showBack: true),
          body: Center(
            child: myAds.status.isLoading
                ? const CircularProgressIndicator()
                : Text(l10n.adNotFound),
          ),
        );
      }
      _fill(ad);
    }

    final listings = store
        .listingsForUser(userId ?? '')
        .where((l) =>
            l.status == ListingStatus.available || l.id == _ad?.listingId)
        .toList();
    final listing = listings.where((l) => l.id == _listingId).firstOrNull;
    if (listing == null && store.status.isSuccess) _listingId = null;

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HivePageTitle(
                title: widget.adId == null ? l10n.createAd : l10n.editAdTitle,
                subtitle: l10n.adFormHelp,
              ),
              const SizedBox(height: 16),
              Text('${l10n.adOpensLabel} *', style: text.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (target, label) in [
                    (AdTarget.listing, l10n.adOpensListing),
                    (AdTarget.store, l10n.adOpensStore),
                  ])
                    HiveChip(
                      label: label,
                      isSelected: _opens == target,
                      onTap: () => setState(() => _opens = target),
                    ),
                ],
              ),
              if (_opens == AdTarget.listing) ...[
                const SizedBox(height: 14),
                if (listings.isEmpty && store.status.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (listings.isEmpty) ...[
                  Text(l10n.adNoListings, style: text.bodySmall),
                  const SizedBox(height: 10),
                  HiveButton(
                    label: l10n.addSaleListing,
                    variant: HiveButtonVariant.outlined,
                    height: 46,
                    borderRadius: 12,
                    onPressed: () => context.push(AppRoutes.addListing),
                  ),
                ] else
                  DropdownButtonFormField<String>(
                    key: ValueKey(listing?.id),
                    isExpanded: true,
                    style: text.bodyLarge,
                    initialValue: listing?.id,
                    hint: Text(l10n.adChooseListing),
                    items: [
                      for (final own in listings)
                        DropdownMenuItem(
                          value: own.id,
                          child: Text(
                            '${own.title} · ${localizedListingPrice(l10n, own)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (id) => setState(() => _listingId = id),
                  ),
              ],
              const SizedBox(height: 16),
              _field(
                label: l10n.adTitleLabel,
                hint: l10n.adTitleHint,
                controller: _titleCtrl,
                max: AdModel.maxTitle,
              ),
              const SizedBox(height: 14),
              _field(
                label: l10n.adBodyLabel,
                hint: l10n.adBodyHint,
                controller: _bodyCtrl,
                max: AdModel.maxBody,
                maxLines: 3,
              ),
              const SizedBox(height: 14),
              Text(l10n.adImageLabel, style: text.titleSmall),
              const SizedBox(height: 4),
              Text(
                _opens == AdTarget.store
                    ? l10n.adStoreNeedsPhoto
                    : l10n.adImageHelp,
                style: text.bodySmall,
              ),
              const SizedBox(height: 10),
              HiveButton(
                label: _hasOwnPhoto ? l10n.adChangePhoto : l10n.adMyPhoto,
                leadingIcon: Icons.add_photo_alternate_outlined,
                variant: HiveButtonVariant.outlined,
                height: 46,
                borderRadius: 12,
                onPressed: _pickPhoto,
              ),
              if (_hasOwnPhoto && _opens == AdTarget.listing) ...[
                const SizedBox(height: 8),
                HiveButton(
                  label: l10n.adListingPhoto,
                  leadingIcon: Icons.menu_book_outlined,
                  variant: HiveButtonVariant.outlined,
                  height: 46,
                  borderRadius: 12,
                  onPressed: () => setState(() {
                    _photo = null;
                    _keepsImage = false;
                  }),
                ),
              ],
              const SizedBox(height: 22),
              Text(l10n.adPreview, style: text.titleLarge),
              const SizedBox(height: 10),
              ListenableBuilder(
                listenable: Listenable.merge([_titleCtrl, _bodyCtrl]),
                builder: (_, __) => _preview(l10n, listing),
              ),
              const SizedBox(height: 22),
              MyProgressButton(
                label: _ad == null ? l10n.publishAd : l10n.saveAd,
                borderRadius: 14,
                onPressedAsync: _publish,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _preview(AppLocalizations l10n, StoreListingModel? listing) {
    String or(String value, String placeholder) =>
        value.trim().isEmpty ? placeholder : value.trim();
    final photo = _photo;
    final imageUrl = _keepsImage ? _ad?.imageUrl : null;
    return AdCard(
      ad: AdModel(
        id: '',
        ownerId: '',
        title: or(_titleCtrl.text, l10n.adTitleHint),
        body: or(_bodyCtrl.text, l10n.adBodyHint),
        opens: _opens,
        imageUrl: imageUrl,
      ),
      image: photo != null
          ? AdPhoto(child: Image.memory(photo.bytes, fit: BoxFit.cover))
          : imageUrl == null && _opens == AdTarget.listing && listing != null
              ? BookCoverArt.listing(
                  listing,
                  width: AdCard.imageWidth,
                  height: AdCard.imageHeight,
                )
              : null,
      onOpen: () {},
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    required int max,
    int maxLines = 1,
  }) =>
      ListenableBuilder(
        listenable: controller,
        builder: (context, _) => HiveTextField(
          label: label,
          hint: hint,
          helperText: '${controller.text.runes.length}/$max',
          controller: controller,
          isRequired: true,
          maxLines: maxLines,
          inputFormatters: [
            if (maxLines == 1) FilteringTextInputFormatter.singleLineFormatter,
            LengthLimitingTextInputFormatter(max),
            TextInputFormatter.withFunction(
              (before, after) => after.text.runes.length > max ? before : after,
            ),
          ],
          validator: (value) => (value?.trim().isEmpty ?? true)
              ? AppLocalizations.of(context).requiredField
              : null,
        ),
      );
}
