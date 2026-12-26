import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';
import '../utils/validators.dart';
import 'hive_text_field.dart';

class PageCountField extends StatelessWidget {
  final TextEditingController controller;
  const PageCountField({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return HiveTextField(
      label: l10n.pageCountLabel,
      hint: '320',
      controller: controller,
      isRequired: true,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(5),
      ],
      validator: (value) => isValidPageCount(int.tryParse(value?.trim() ?? ''))
          ? null
          : l10n.enterValidNumber,
    );
  }
}
