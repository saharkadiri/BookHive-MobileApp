import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../logic/store_bloc.dart';

///  Working Store Filter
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
    _listingType = st.activeFilter;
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
    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(
            'Store filters',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontFamily: 'Georgia',
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Find the right book, in the right condition.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 18),

          Text('Listing type', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _types
                .map((t) => HiveChip(
                      label: t,
                      isSelected: _listingType == t,
                      onTap: () {
                        if (t == 'For exchange') {
                          MySnackBar.showInfo(
                            context,
                            'This feature is left for Sprint 2.',
                          );
                          return;
                        }
                        setState(() => _listingType = t);
                      },
                    ))
                .toList(),
          ),
          const SizedBox(height: 18),

          Text('Category / genre',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _genres
                .map((g) => HiveChip(
                      label: g,
                      isSelected: _genre == g,
                      onTap: () => setState(() => _genre = g),
                    ))
                .toList(),
          ),
          const SizedBox(height: 18),

          Text('Book condition', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _conditions
                .map((c) => HiveChip(
                      label: c,
                      isSelected: _condition == c,
                      onTap: () => setState(() => _condition = c),
                    ))
                .toList(),
          ),
          const SizedBox(height: 18),

          Text(
            'Price range · sale listings only',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    prefixText: 'Min  ',
                    suffixText: ' DA',
                    hintText: '0',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _maxCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    prefixText: 'Max  ',
                    suffixText: ' DA',
                    hintText: '3000',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            "Exchange listings don't have a price.",
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: context.textSecondary),
          ),
          const SizedBox(height: 24),

          HiveButton(
            label: 'Show matching listings',
            borderRadius: 14,
            onPressed: _apply,
          ),
          const SizedBox(height: 10),
          HiveButton(
            label: 'Reset filters',
            variant: HiveButtonVariant.outlined,
            borderRadius: 14,
            onPressed: _reset,
          ),
        ],
      ),
    );
  }
}
