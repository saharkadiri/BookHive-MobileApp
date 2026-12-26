import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/genre_localization.dart';
import '../../../../core/localization/listing_localization.dart';
import '../../../../core/models/book_model.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/media_service.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/book_picker_sheet.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/page_count_field.dart';
import '../../../../core/widgets/photo_picker.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../discovery/data/book_repository.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../logic/store_bloc.dart';

class AddListingScreen extends StatefulWidget {
  final bool isExchange;
  const AddListingScreen({super.key, this.isExchange = false});

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _authorCtrl = TextEditingController();
  final _pagesCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  late final _phoneCtrl = TextEditingController(
    text: context.read<AuthBloc>().state.user?.phone ?? '',
  );

  BookModel? _book;
  PickedPhoto? _photo;
  String _genre = AppGenres.bookCategories.first;
  String _language = AppGenres.bookLanguages.first;
  String _condition = 'Like new';
  String _format = AppGenres.bookFormats.first;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _pagesCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _noteCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickBook() async {
    final book = await showBookPicker(
      context,
      title: AppLocalizations.of(context).pickFromCatalogue,
    );
    if (book == null || !mounted) return;
    setState(() {
      _book = book;
      _titleCtrl.text = book.title;
      _authorCtrl.text = book.author;
      if (AppGenres.bookCategories.contains(book.genre)) _genre = book.genre;
      if (book.language.isNotEmpty) _language = book.language;
    });
  }

  Future<void> _pickPhoto() async {
    final photo = await pickPhotoOrExplain(context);
    if (photo != null && mounted) setState(() => _photo = photo);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      MySnackBar.showError(
        context,
        AppLocalizations.of(context).checkHighlightedFields,
      );
      return;
    }
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;

    var book = _book;
    if (book == null) {
      final added = await addAndWait(
        context.read<BookCatalogBloc>(),
        BookAddRequested(
          NewBook(
            title: _titleCtrl.text,
            author: _authorCtrl.text,
            genre: _genre,
            language: _language,
            pages: int.parse(_pagesCtrl.text.trim()),
          ),
        ),
        resultOf: (state) => state.lastResult,
      );
      if (!mounted) return;
      book = added.data;
      if (book == null) {
        MySnackBar.showError(context, added.message);
        return;
      }
      _book = book;
    }

    final result = await addAndWait(
      context.read<StoreBloc>(),
      StoreListingAdded(
        StoreListingModel(
          id: '',
          bookId: book.id,
          title: book.title,
          author: book.author,
          description: _descCtrl.text.trim(),
          genre: book.genre,
          condition: _condition,
          format: _format,
          language: _language,
          type: widget.isExchange ? ListingType.exchange : ListingType.sale,
          priceDa: widget.isExchange ? null : int.parse(_priceCtrl.text.trim()),
          exchangeNote: widget.isExchange ? _noteCtrl.text.trim() : null,
          sellerId: user.id,
          sellerName: user.fullName,
          sellerUsername: user.username,
          sellerCity: user.city,
          sellerPhone: _phoneCtrl.text.trim(),
          coverStartColor: book.coverStartColor,
          coverEndColor: book.coverEndColor,
          coverTextColor: book.coverTextColor,
        ),
        photo: _photo,
      ),
      resultOf: (state) => state.lastResult,
    );
    if (!mounted) return;
    final listing = result.data;
    if (!result.success || listing is! StoreListingModel) {
      MySnackBar.showError(context, result.message);
      return;
    }
    if (_phoneCtrl.text.trim() != user.phone) {
      context.read<AuthBloc>().add(const AuthCheckRequested());
    }
    context.read<BookCatalogBloc>().add(const BooksLoadRequested());
    if (widget.isExchange) {
      MySnackBar.showSuccess(
        context,
        AppLocalizations.of(context).exchangePublished,
      );
      context
        ..go(AppRoutes.store)
        ..push(AppRoutes.myStore);
    } else {
      MySnackBar.showSuccess(
        context,
        AppLocalizations.of(context).listingPublished,
      );
      context.canPop() ? context.pop() : context.go(AppRoutes.myStore);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final book = _book;
    String? required(String? value) =>
        (value?.trim().isEmpty ?? true) ? l10n.requiredField : null;

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            HivePageTitle(
              title:
                  widget.isExchange ? l10n.addExchangeTitle : l10n.addSaleTitle,
              subtitle: l10n.addListingHelp,
            ),
            const SizedBox(height: 14),
            HiveButton(
              label: l10n.pickFromCatalogue,
              leadingIcon: Icons.auto_stories_outlined,
              variant: HiveButtonVariant.outlined,
              height: 46,
              borderRadius: 14,
              onPressed: _pickBook,
            ),
            const SizedBox(height: 14),
            HiveCard(
              child: Row(
                children: [
                  _cover(l10n),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.bookCoverLabel, style: text.titleSmall),
                        const SizedBox(height: 4),
                        Text(l10n.bookCoverHelp, style: text.bodySmall),
                        const SizedBox(height: 10),
                        HiveButton(
                          label:
                              _photo == null ? l10n.addCover : l10n.changeCover,
                          variant: HiveButtonVariant.outlined,
                          height: 42,
                          borderRadius: 12,
                          onPressed: _pickPhoto,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (book == null) ...[
              HiveTextField(
                label: l10n.bookTitleLabel,
                hint: 'Honey & Spice',
                controller: _titleCtrl,
                isRequired: true,
                onChanged: (_) => setState(() {}),
                validator: required,
              ),
              const SizedBox(height: 14),
              HiveTextField(
                label: l10n.authorLabel,
                hint: 'Bolu Babalola',
                controller: _authorCtrl,
                isRequired: true,
                onChanged: (_) => setState(() {}),
                validator: required,
              ),
              const SizedBox(height: 14),
              PageCountField(controller: _pagesCtrl),
              const SizedBox(height: 14),
              Text('${l10n.filterCategoryGenre} *', style: text.titleSmall),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                style: Theme.of(context).textTheme.bodyLarge,
                initialValue: _genre,
                items: [
                  for (final genre in AppGenres.bookCategories)
                    DropdownMenuItem(
                      value: genre,
                      child: Text(localizedGenre(l10n, genre)),
                    ),
                ],
                onChanged: (value) => setState(() => _genre = value ?? _genre),
              ),
            ] else
              HiveCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(book.title, style: text.titleMedium),
                          Text(
                            [
                              book.author,
                              if (book.genre.isNotEmpty)
                                localizedGenre(l10n, book.genre),
                            ].join(' · '),
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.chooseAnotherBook,
                      onPressed: () => setState(() => _book = null),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            HiveTextField(
              label: l10n.descriptionLabel,
              hint: l10n.listingDescriptionHint,
              controller: _descCtrl,
              isRequired: true,
              maxLines: 3,
              validator: required,
            ),
            const SizedBox(height: 14),
            _choices(
              label: l10n.bookLanguageLabel,
              values: {...AppGenres.bookLanguages, _language},
              selected: _language,
              labelOf: (value) => localizedLanguage(l10n, value),
              onSelected: (value) => _language = value,
            ),
            _choices(
              label: l10n.filterBookCondition,
              values: AppGenres.bookConditions,
              selected: _condition,
              labelOf: (value) => localizedListingCondition(l10n, value),
              onSelected: (value) => _condition = value,
            ),
            _choices(
              label: l10n.formatLabel,
              values: AppGenres.bookFormats,
              selected: _format,
              labelOf: (value) => localizedFormat(l10n, value),
              onSelected: (value) => _format = value,
            ),
            if (widget.isExchange)
              HiveTextField(
                label: l10n.exchangeWishLabel,
                hint: l10n.exchangeWishHint,
                controller: _noteCtrl,
                isRequired: true,
                validator: required,
              )
            else
              HiveTextField(
                label: l10n.sellingPriceDA,
                hint: '1500',
                controller: _priceCtrl,
                isRequired: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(7),
                ],
                validator: (value) => (int.tryParse(value ?? '') ?? 0) > 0
                    ? null
                    : l10n.enterValidPrice,
              ),
            const SizedBox(height: 14),
            HiveTextField(
              label: l10n.contactPhoneLabel,
              hint: '+213 551 23 45 67',
              helperText: widget.isExchange
                  ? l10n.phoneSharedAfterSwap
                  : l10n.phoneShownToBuyers,
              controller: _phoneCtrl,
              isRequired: true,
              keyboardType: TextInputType.phone,
              inputFormatters: const [PhoneInputFormatter()],
              validator: (value) =>
                  isValidPhone(value) ? null : l10n.enterValidPhone,
            ),
            const SizedBox(height: 22),
            MyProgressButton(
              label:
                  widget.isExchange ? l10n.publishExchange : l10n.publishSale,
              borderRadius: 14,
              onPressedAsync: _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _cover(AppLocalizations l10n) {
    const width = 76.0;
    const height = 110.0;
    final photo = _photo;
    if (photo != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          photo.bytes,
          width: width,
          height: height,
          fit: BoxFit.cover,
        ),
      );
    }
    final book = _book;
    if (book != null) {
      return BookCoverArt.book(book, width: width, height: height);
    }
    return BookCoverArt(
      title: _titleCtrl.text.isEmpty ? l10n.bookTitleLabel : _titleCtrl.text,
      author: _authorCtrl.text.isEmpty ? l10n.authorLabel : _authorCtrl.text,
      startColor: const Color(0xFFD9958F),
      endColor: const Color(0xFFB56B65),
      textColor: const Color(0xFF2B1412),
      width: width,
      height: height,
    );
  }

  Widget _choices({
    required String label,
    required Iterable<String> values,
    required String selected,
    required String Function(String value) labelOf,
    required void Function(String value) onSelected,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$label *', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in values)
                  HiveChip(
                    label: labelOf(value),
                    isSelected: value == selected,
                    onTap: () => setState(() => onSelected(value)),
                  ),
              ],
            ),
          ],
        ),
      );
}
