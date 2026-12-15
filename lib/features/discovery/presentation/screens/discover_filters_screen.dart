import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/book_catalog_bloc.dart';

/// Discover Filters
class DiscoverFiltersScreen extends StatefulWidget {
  const DiscoverFiltersScreen({super.key});

  @override
  State<DiscoverFiltersScreen> createState() => _DiscoverFiltersScreenState();
}

class _DiscoverFiltersScreenState extends State<DiscoverFiltersScreen> {
  static final _genres = [
    'All genres',
    ...AppGenres.bookCategories,
  ];

  static const _languages = [
    'All languages',
    'English',
    'French',
    'Arabic',
  ];

  static const _ratingOptions = <(String key, double value)>[
    ('any', 0.0),
    ('3', 3.0),
    ('4', 4.0),
    ('4.5', 4.5),
  ];

  late String _genre;
  late String _language;
  late double _minRating;
  late bool _forSaleOnly;

  @override
  void initState() {
    super.initState();
    final st = context.read<BookCatalogBloc>().state;
    _genre = _genres.contains(st.filterGenre) ? st.filterGenre : 'All genres';
    _language = _languages.contains(st.filterLanguage)
        ? st.filterLanguage
        : 'All languages';
    _minRating = st.filterMinRating;
    _forSaleOnly = st.filterForSaleOnly;
  }

  void _reset() {
    setState(() {
      _genre = 'All genres';
      _language = 'All languages';
      _minRating = 0.0;
      _forSaleOnly = false;
    });
    context.read<BookCatalogBloc>().add(const DiscoverFiltersReset());
  }

  void _apply() {
    context.read<BookCatalogBloc>().add(
          DiscoverFiltersApplied(
            genre: _genre,
            language: _language,
            minRating: _minRating,
            forSaleOnly: _forSaleOnly,
          ),
        );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String genreLabel(String genre) => switch (genre) {
          'All genres' => l10n.filterAllGenres,
          'For you' => l10n.categoryForYou,
          'Fiction' => l10n.categoryFiction,
          'Romance' => l10n.categoryRomance,
          'Mystery' => l10n.categoryMystery,
          'Fantasy' => l10n.categoryFantasy,
          'Nonfiction' => l10n.categoryNonfiction,
          'Contemporary' => l10n.categoryContemporary,
          'Historical' => l10n.categoryHistorical,
          'Satire' => l10n.categorySatire,
          _ => genre,
        };
    String ratingLabel(String key) => switch (key) {
          'any' => l10n.filterAnyRating,
          '3' => '3+ ${l10n.starsLabel}',
          '4' => '4+ ${l10n.starsLabel}',
          _ => '4.5+ ${l10n.starsLabel}',
        };
    String languageLabel(String language) =>
        language == 'All languages' ? l10n.filterAllLanguages : language;
    return Scaffold(
      appBar: const HiveAppBar(showBack: true, showBrand: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            l10n.filtersTitle,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 20),

          // Genre
          Text(l10n.filterGenre, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _genre,
            items: _genres
                .map((g) =>
                    DropdownMenuItem(value: g, child: Text(genreLabel(g))))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _genre = v);
            },
          ),
          const SizedBox(height: 16),

          // Language & Minimum rating side by side (matches Screen 09)
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.filterLanguage,
                        style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _language,
                      isExpanded: true,
                      items: _languages
                          .map((l) => DropdownMenuItem(
                              value: l, child: Text(languageLabel(l))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _language = v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.filterMinimumRating,
                        style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<double>(
                      initialValue: _minRating,
                      isExpanded: true,
                      items: _ratingOptions
                          .map((opt) => DropdownMenuItem(
                              value: opt.$2, child: Text(ratingLabel(opt.$1))))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _minRating = v);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // For sale
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.filterForSaleOnly,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: Text(
              l10n.filterShowListings,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            activeThumbColor: AppColors.honey,
            value: _forSaleOnly,
            onChanged: (v) => setState(() => _forSaleOnly = v),
          ),
          const SizedBox(height: 24),

          // Reset and Show books buttons
          Row(
            children: [
              Expanded(
                child: HiveButton(
                  label: l10n.filterReset,
                  variant: HiveButtonVariant.outlined,
                  borderRadius: 14,
                  onPressed: _reset,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HiveButton(
                  label: l10n.filterShowBooks,
                  variant: HiveButtonVariant.primary,
                  borderRadius: 14,
                  onPressed: _apply,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
