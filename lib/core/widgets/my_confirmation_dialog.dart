import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'hive_button.dart';

/// Standardized reusable confirmation dialog guarding destructive actions
/// (logout, delete post, delete note, remove listing, remove book).
class MyConfirmationDialog extends StatelessWidget {
  final String title;
  final String message;
  final String? highlightText;
  final String confirmLabel;
  final String cancelLabel;
  final bool isDestructive;

  const MyConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    this.highlightText,
    required this.confirmLabel,
    this.cancelLabel = 'Cancel',
    this.isDestructive = true,
  });

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String? highlightText,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    bool isDestructive = true,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (_) => MyConfirmationDialog(
        title: title,
        message: message,
        highlightText: highlightText,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        isDestructive: isDestructive,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message, style: Theme.of(context).textTheme.bodyMedium),
            if (highlightText != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.surfaceAltColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  highlightText!,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: HiveButton(
                    label: cancelLabel,
                    variant: HiveButtonVariant.outlined,
                    borderRadius: 12,
                    height: 46,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: HiveButton(
                    label: confirmLabel,
                    variant: isDestructive
                        ? HiveButtonVariant.danger
                        : HiveButtonVariant.primary,
                    borderRadius: 12,
                    height: 46,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
