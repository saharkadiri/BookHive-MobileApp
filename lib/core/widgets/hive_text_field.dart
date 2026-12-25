import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class HiveTextField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final String? helperText;
  final bool isPassword;
  final bool isRequired;
  final int maxLines;
  final TextInputType keyboardType;
  final IconData? suffixIcon;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;

  const HiveTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.helperText,
    this.isPassword = false,
    this.isRequired = false,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.inputFormatters,
  });

  @override
  State<HiveTextField> createState() => _HiveTextFieldState();
}

class _HiveTextFieldState extends State<HiveTextField> {
  late bool _obscure;

  @override
  void initState() {
    super.initState();
    _obscure = widget.isPassword;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                widget.label,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            if (widget.isRequired)
              const Text(
                ' *',
                style: TextStyle(
                    color: AppColors.honeyDark, fontWeight: FontWeight.w700),
              ),
          ],
        ),
        const SizedBox(height: 8),
        // Named after its label, also when the hint is gone.
        Semantics(
          label: widget.label,
          child: TextFormField(
            controller: widget.controller,
            obscureText: _obscure,
            maxLines: widget.isPassword ? 1 : widget.maxLines,
            keyboardType: widget.keyboardType,
            validator: widget.validator,
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            onChanged: widget.onChanged,
            inputFormatters: widget.inputFormatters,
            decoration: InputDecoration(
              hintText: widget.hint,
              suffixIcon: widget.isPassword
                  ? IconButton(
                      tooltip: _obscure ? l10n.showPassword : l10n.hidePassword,
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                        color: context.textSecondary,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    )
                  : (widget.suffixIcon != null
                      ? Icon(widget.suffixIcon,
                          size: 20, color: context.textSecondary)
                      : null),
            ),
          ),
        ),
        if (widget.helperText != null) ...[
          const SizedBox(height: 6),
          Text(widget.helperText!,
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}

class HiveSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final VoidCallback? onFilterTap;

  /// Shown on the filter button when it is more than zero.
  final int activeFilterCount;
  final bool readOnly;
  final bool filledWarm;

  const HiveSearchBar({
    super.key,
    this.controller,
    required this.hint,
    this.onChanged,
    this.onTap,
    this.onFilterTap,
    this.activeFilterCount = 0,
    this.readOnly = false,
    this.filledWarm = true,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = filledWarm
        ? (context.isDark ? AppColors.darkSurfaceAlt : const Color(0xFFFAF3DD))
        : context.cardColor;

    final bar = Container(
      height: 50,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: filledWarm ? Colors.transparent : context.borderColor,
        ),
      ),
      padding: const EdgeInsetsDirectional.only(start: 14, end: 6),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: context.textSecondary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              readOnly: readOnly,
              onTap: onTap,
              onChanged: onChanged,
              style: TextStyle(color: context.textPrimary, fontSize: 14.5),
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (onFilterTap != null)
            Tooltip(
              message: AppLocalizations.of(context).filtersTitle,
              child: InkWell(
                onTap: onFilterTap,
                borderRadius: BorderRadius.circular(11),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.espresso,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.filter_list_rounded,
                    color: AppColors.honey,
                    size: 20,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (onFilterTap == null || activeFilterCount == 0) return bar;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        bar,
        PositionedDirectional(
          end: 2,
          top: -4,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.honey,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: AppColors.espresso, width: 1.2),
              ),
              child: Text(
                '$activeFilterCount',
                style: const TextStyle(
                  color: AppColors.espresso,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
