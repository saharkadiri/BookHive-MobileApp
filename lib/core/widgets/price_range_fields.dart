import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';

class PriceRangeFields extends StatelessWidget {
  final TextEditingController minController;
  final TextEditingController maxController;

  const PriceRangeFields({
    super.key,
    required this.minController,
    required this.maxController,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget field(TextEditingController controller, String label) => Expanded(
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: label, suffixText: 'DA'),
          ),
        );
    return Row(
      children: [
        field(minController, l10n.filterMin),
        const SizedBox(width: 12),
        field(maxController, l10n.filterMax),
      ],
    );
  }
}
