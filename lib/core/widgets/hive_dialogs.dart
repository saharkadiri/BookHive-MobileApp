import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/listing_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'hive_button.dart';
import 'my_confirmation_dialog.dart';
import 'my_snack_bar.dart';
import '../../l10n/app_localizations.dart';

/// Reusable confirmation bottom sheet delegating to [MyConfirmationDialog].
Future<bool> showHiveConfirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  String? highlightText,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool isDestructive = true,
}) {
  return MyConfirmationDialog.show(
    context,
    title: title,
    message: message,
    highlightText: highlightText,
    confirmLabel: confirmLabel,
    cancelLabel: cancelLabel,
    isDestructive: isDestructive,
  );
}

/// Shows seller name & phone number cleanly — contact happens outside the app per spec.
Future<void> showSellerContactSheet(
  BuildContext context, {
  required StoreListingModel listing,
}) {
  if (listing.sellerPhone.trim().isEmpty) return Future<void>.value();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      final l10n = AppLocalizations.of(ctx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                listing.isForSale ? l10n.contactSeller : l10n.arrangeExchange,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.contactOutsideApp,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: ctx.surfaceAltColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ctx.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing.sellerName,
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${listing.sellerCity} · ${listing.title} (${listing.formattedPrice})',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.phone_outlined,
                            size: 18, color: AppColors.honeyDark),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            listing.sellerPhone,
                            style:
                                Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              HiveButton(
                label: l10n.copyPhoneNumber,
                leadingIcon: Icons.copy_rounded,
                borderRadius: 12,
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: listing.sellerPhone),
                  );
                  if (!context.mounted || !ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  MySnackBar.showSuccess(
                    context,
                    l10n.phoneCopied(listing.sellerPhone),
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
