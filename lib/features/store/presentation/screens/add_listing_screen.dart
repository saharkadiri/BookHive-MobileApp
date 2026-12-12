import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/my_progress_button.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../logic/store_bloc.dart';

/// Add a book for sale or exchange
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
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _exchangeNoteCtrl = TextEditingController(text: 'Looking for fantasy');
  final _phoneCtrl = TextEditingController();

  String _selectedGenre = AppGenres.bookCategories.first;
  String _selectedLanguage = 'English';
  String _selectedCondition = 'Like new';
  String _linkedBookId = 'custom';
  int _selectedCoverStyle = 0;

  static const _coverPalettes = [
    (Color(0xFFD9958F), Color(0xFFB56B65), Color(0xFF2B1412)),
    (Color(0xFFF6C619), Color(0xFFD69F10), Color(0xFF1F160A)),
    (Color(0xFF28594B), Color(0xFF1A3A31), Colors.white),
    (Color(0xFF21425A), Color(0xFF152A3B), Colors.white),
    (Color(0xFF5D3487), Color(0xFF3E1F5E), Colors.white),
  ];

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthBloc>().state.user;
    if (user != null) {
      _phoneCtrl.text = user.phone;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _exchangeNoteCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _pickFromCatalogue() {
    final books = context.read<BookCatalogBloc>().state.books;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView.builder(
        shrinkWrap: true,
        itemCount: books.length,
        itemBuilder: (_, i) {
          final b = books[i];
          return ListTile(
            title: Text(b.title),
            subtitle: Text(b.author),
            trailing: const Icon(Icons.add_circle_outline_rounded),
            onTap: () {
              setState(() {
                _linkedBookId = b.id;
                _titleCtrl.text = b.title;
                _authorCtrl.text = b.author;
                _descCtrl.text = b.description;
                _selectedLanguage = b.language;
                if (AppGenres.bookCategories.contains(b.genre)) {
                  _selectedGenre = b.genre;
                }
              });
              Navigator.of(ctx).pop();
            },
          );
        },
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;

    final palette = _coverPalettes[_selectedCoverStyle];
    final listing = StoreListingModel(
      id: 'l_${DateTime.now().millisecondsSinceEpoch}',
      bookId: _linkedBookId,
      title: _titleCtrl.text.trim(),
      author: _authorCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      genre: _selectedGenre,
      condition: _selectedCondition,
      language: _selectedLanguage,
      type: widget.isExchange ? ListingType.exchange : ListingType.sale,
      priceDa: widget.isExchange ? null : int.tryParse(_priceCtrl.text.trim()),
      exchangeNote: widget.isExchange ? _exchangeNoteCtrl.text.trim() : null,
      sellerId: user.id,
      sellerName: user.fullName,
      sellerUsername: user.username,
      sellerCity: user.city,
      sellerPhone: _phoneCtrl.text.trim(),
      sellerRating: user.sellerRating,
      sellerReviewCount: user.sellerReviewCount,
      coverStartColor: palette.$1,
      coverEndColor: palette.$2,
      coverTextColor: palette.$3,
    );

    final storeBloc = context.read<StoreBloc>();
    final previousResult = storeBloc.state.lastResult;
    storeBloc.add(StoreListingAdded(listing));
    final resultState = await storeBloc.stream.firstWhere(
      (state) =>
          !state.status.isLoading &&
          state.lastResult != null &&
          !identical(state.lastResult, previousResult),
    );
    if (!mounted) return;
    if (resultState.lastResult?.success == true) {
      if (_phoneCtrl.text.trim().isNotEmpty) {
        context.read<AuthBloc>().add(const AuthCheckRequested());
      }
      MySnackBar.showSuccess(context, resultState.lastResult!.message);
      context.pop();
    } else {
      MySnackBar.showError(
        context,
        resultState.lastResult?.message ?? 'Could not publish the listing.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _coverPalettes[_selectedCoverStyle];

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            Text(
              widget.isExchange
                  ? 'Add an exchange proposal'
                  : 'Add a book for sale',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontFamily: 'Georgia',
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Fields marked * are required. Your listing is public.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),

            // Quick-fill
            HiveButton(
              label: 'Pick an existing book from catalogue',
              leadingIcon: Icons.auto_stories_outlined,
              variant: HiveButtonVariant.outlined,
              height: 44,
              borderRadius: 12,
              onPressed: _pickFromCatalogue,
            ),
            const SizedBox(height: 16),

            // Cover preview
            HiveCard(
              child: Row(
                children: [
                  BookCoverArt(
                    title: _titleCtrl.text.isEmpty
                        ? 'Book Title'
                        : _titleCtrl.text,
                    author: _authorCtrl.text.isEmpty
                        ? 'Author Name'
                        : _authorCtrl.text,
                    startColor: palette.$1,
                    endColor: palette.$2,
                    textColor: palette.$3,
                    width: 68,
                    height: 98,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Book cover *',
                            style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 4),
                        Text(
                          'Pick a cover tone or photo for your copy',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: List.generate(_coverPalettes.length, (i) {
                            final active = i == _selectedCoverStyle;
                            return GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedCoverStyle = i),
                              child: Container(
                                width: 26,
                                height: 26,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  color: _coverPalettes[i].$1,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: active
                                        ? AppColors.espresso
                                        : Colors.transparent,
                                    width: 2.2,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            HiveTextField(
              label: 'Book title',
              hint: 'e.g. Honey & Spice',
              controller: _titleCtrl,
              isRequired: true,
              onChanged: (_) => setState(() {}),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title is required' : null,
            ),
            const SizedBox(height: 14),
            HiveTextField(
              label: 'Author',
              hint: 'e.g. Bolu Babalola',
              controller: _authorCtrl,
              isRequired: true,
              onChanged: (_) => setState(() {}),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Author is required' : null,
            ),
            const SizedBox(height: 14),
            HiveTextField(
              label: 'Description',
              hint: 'Describe the condition, edition, and any notes...',
              controller: _descCtrl,
              isRequired: true,
              maxLines: 3,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Description is required'
                  : null,
            ),
            const SizedBox(height: 14),

            // Genre dropdown
            Text('Category / genre *',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _selectedGenre,
              items: AppGenres.bookCategories
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedGenre = v);
              },
            ),
            const SizedBox(height: 14),

            Text('Book language *',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: {
                'English',
                'French',
                'Arabic',
                if (_selectedLanguage.trim().isNotEmpty) _selectedLanguage,
              }
                  .map(
                    (language) => HiveChip(
                      label: language,
                      isSelected: _selectedLanguage == language,
                      onTap: () =>
                          setState(() => _selectedLanguage = language),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),

            // Book condition
            Text('Book condition *',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppGenres.bookConditions
                  .map(
                    (c) => HiveChip(
                      label: c,
                      isSelected: _selectedCondition == c,
                      onTap: () => setState(() => _selectedCondition = c),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),

            if (!widget.isExchange)
              HiveTextField(
                label: 'Selling price (DA)',
                hint: 'e.g. 1500',
                controller: _priceCtrl,
                isRequired: true,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  if (n == null || n <= 0) {
                    return 'Enter a valid price in DA';
                  }
                  return null;
                },
              )
            else
              HiveTextField(
                label: 'What would you like in exchange?',
                hint: 'e.g. Looking for fantasy or classics',
                controller: _exchangeNoteCtrl,
                isRequired: true,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Add a swap preference'
                    : null,
              ),
            const SizedBox(height: 14),

            HiveTextField(
              label: 'Contact phone number',
              hint: '+213 551 23 45 67',
              controller: _phoneCtrl,
              isRequired: true,
              keyboardType: TextInputType.phone,
              validator: (v) => (v == null || v.trim().length < 8)
                  ? 'Phone number is needed for buyers'
                  : null,
            ),
            const SizedBox(height: 22),

            BlocBuilder<StoreBloc, StoreState>(
              builder: (context, storeState) => MyProgressButton(
                label: widget.isExchange
                    ? 'Publish exchange listing'
                    : 'Publish book for sale',
                borderRadius: 14,
                isLoading: storeState.status.isLoading,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
