import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import 'hive_button.dart';

/// Standardized async progress button that disables taps and renders a spinner
/// while an operation is executing (via [isLoading] or [onPressedAsync]).
class MyProgressButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final Future<void> Function()? onPressedAsync;
  final bool isLoading;
  final HiveButtonVariant variant;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool isExpanded;
  final double? height;
  final double borderRadius;

  const MyProgressButton({
    super.key,
    required this.label,
    this.onPressed,
    this.onPressedAsync,
    this.isLoading = false,
    this.variant = HiveButtonVariant.primary,
    this.leadingIcon,
    this.trailingIcon,
    this.isExpanded = true,
    this.height,
    this.borderRadius = AppDimensions.radiusPill,
  });

  @override
  State<MyProgressButton> createState() => _MyProgressButtonState();
}

class _MyProgressButtonState extends State<MyProgressButton> {
  bool _internalBusy = false;

  Future<void> _handlePress() async {
    if (widget.isLoading || _internalBusy) return;
    if (widget.onPressedAsync != null) {
      setState(() => _internalBusy = true);
      try {
        await widget.onPressedAsync!();
      } finally {
        if (mounted) setState(() => _internalBusy = false);
      }
      return;
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.isLoading || _internalBusy;
    final enabled =
        !busy && (widget.onPressed != null || widget.onPressedAsync != null);

    return HiveButton(
      label: widget.label,
      variant: widget.variant,
      leadingIcon: widget.leadingIcon,
      trailingIcon: widget.trailingIcon,
      isLoading: busy,
      isExpanded: widget.isExpanded,
      height: widget.height,
      borderRadius: widget.borderRadius,
      onPressed: enabled ? _handlePress : null,
    );
  }
}
