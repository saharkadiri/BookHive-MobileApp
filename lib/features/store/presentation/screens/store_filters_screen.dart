import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/genre_localization.dart';
import '../../../../core/localization/listing_localization.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/price_range_fields.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/store_bloc.dart';

class StoreFiltersScreen extends StatefulWidget {
  const StoreFiltersScreen({super.key});

  @override
  State<StoreFiltersScreen> createState() => _StoreFiltersScreenState();
}

class _StoreFiltersScreenState extends State<StoreFiltersScreen> {
  static const _types = ['All listings', 'For sale', 'For exchange'];
  static const _genres = [
    'All genres',
    'Fiction',
    'Fantasy',
    'Romance',
    'Mystery',
    'Nonfiction',
  ];
  static const _conditions = ['Any', 'New', 'Like new', 'Good', 'Fair'];

  late String _listingType;
  late String _genre;
  late String _condition;
  late final TextEditingController _minCtrl;
  late final TextEditingController _maxCtrl;

  @override
  void initState() {
    super.initState();
    final st = context.read<StoreBloc>().state;
    _listingType =
        _types.contains(st.activeFilter) ? st.activeFilter : 'All listings';
    _genre = _genres.contains(st.filterGenre) ? st.filterGenre : 'All genres';
    _condition =
        _conditions.contains(st.filterCondition) ? st.filterCondition : 'Any';
    _minCtrl = TextEditingController(
      text: st.minPriceDa != null ? '${st.minPriceDa}' : '',
    );
    _maxCtrl = TextEditingController(
      text: st.maxPriceDa != null ? '${st.maxPriceDa}' : '',
    );
  }

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  void _apply() {
    final minP = int.tryParse(_minCtrl.text.trim());
    final maxP = int.tryParse(_maxCtrl.text.trim());
    context.read<StoreBloc>().add(
          StoreFiltersApplied(
            listingType: _listingType,
            genre: _genre,
            condition: _condition,
            minPriceDa: minP,
            maxPriceDa: maxP,
          ),
        );
    context.pop();
  }

  void _reset() {
    setState(() {
      _listingType = 'All listings';
      _genre = 'All genres';
      _condition = 'Any';
      _minCtrl.clear();
      _maxCtrl.clear();
    });
    context.read<StoreBloc>().add(const StoreFiltersReset());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String localized(String value) => switch (value) {
          'All listings' => l10n.allListings,
          'For sale' => l10n.forSale,
          'For exchange' => l10n.forExchange,
          'Any' => l10n.anyLabel,
          _ => localizedGenre(l10n, localizedListingCondition(l10n, value)),
        };
    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(
            l10n.storeFiltersTitle,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.filterFindRightBook,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          Text(l10n.filterListingType,
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _types
                .map((t) => HiveChip(
                      label: localized(t),
                      isSelected: _listingType == t,
                      onTap: () => setState(() => _listingType = t),
                    ))
                .toList(),
          ),
          const SizedBox(height: 18),
          Text(l10n.filterCategoryGenre,
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _genres
                .map((g) => HiveChip(
                      label: localized(g),
                      isSelected: _genre == g,
                      onTap: () => setState(() => _genre = g),
                    ))
                .toList(),
          ),
          const SizedBox(height: 18),
          Text(l10n.filterBookCondition,
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _conditions
                .map((c) => HiveChip(
                      label: localized(c),
                      isSelected: _condition == c,
                      onTap: () => setState(() => _condition = c),
                    ))
                .toList(),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.filterPriceRange,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          PriceRangeFields(
            minController: _minCtrl,
            maxController: _maxCtrl,
            enabled: _listingType != 'For exchange',
          ),
          const SizedBox(height: 6),
          Text(
            l10n.filterExchangeNoPrice,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: context.textSecondary),
          ),
          const SizedBox(height: 24),
          HiveButton(
            label: l10n.filterShowMatchingListings,
            borderRadius: 14,
            onPressed: _apply,
          ),
          const SizedBox(height: 10),
          HiveButton(
            label: l10n.filterResetFilters,
            variant: HiveButtonVariant.outlined,
            borderRadius: 14,
            onPressed: _reset,
          ),
        ],
      ),
    );
  }
}
