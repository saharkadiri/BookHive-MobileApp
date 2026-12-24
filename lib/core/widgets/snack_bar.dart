import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../localization/error_localization.dart';
import '../models/return_result.dart';
import '../theme/app_colors.dart';

class MySnackBar {
  const MySnackBar._();

  static void showSuccess(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
  }) {
    _show(
      context,
      message: message,
      icon: Icons.check_circle_outline_rounded,
      backgroundColor: AppColors.espresso,
      iconColor: AppColors.honey,
      duration: duration,
    );
  }

  static void showError(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 3),
  }) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    _show(
      context,
      message: l10n == null ? message : localizedError(l10n, message),
      icon: Icons.error_outline_rounded,
      backgroundColor: AppColors.danger,
      iconColor: Colors.white,
      duration: duration,
    );
  }

  static void showInfo(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 2),
  }) {
    _show(
      context,
      message: message,
      icon: Icons.info_outline_rounded,
      backgroundColor: AppColors.espresso,
      iconColor: AppColors.honeySoft,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  }

  static void showFromResult(
      BuildContext context, ReturnResult<dynamic> result) {
    if (result.success) {
      showSuccess(context, result.message);
    } else {
      showError(context, result.message);
    }
  }

  static void _show(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color backgroundColor,
    required Color iconColor,
    String? actionLabel,
    VoidCallback? onAction,
    required Duration duration,
  }) {
    final content = Row(
      children: [
        Icon(icon, size: 18, color: iconColor),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

    // A snack bar would be hidden behind an open sheet.
    final route = ModalRoute.of(context);
    if (route is PopupRoute && route.isCurrent) {
      _showAboveSheet(context, content, shape, backgroundColor, duration);
      return;
    }

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: duration,
        // Bars with an action would otherwise stay until they are closed.
        persist: false,
        behavior: SnackBarBehavior.floating,
        backgroundColor: backgroundColor,
        shape: shape,
        content: content,
        action: (actionLabel != null && onAction != null)
            ? SnackBarAction(
                label: actionLabel,
                textColor: AppColors.honey,
                onPressed: onAction,
              )
            : null,
      ),
    );
  }

  static OverlayEntry? _banner;

  static void _showAboveSheet(
    BuildContext context,
    Widget content,
    ShapeBorder shape,
    Color color,
    Duration duration,
  ) {
    _removeBanner(_banner);
    final entry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.paddingOf(context).top + 12,
        left: 16,
        right: 16,
        child: Semantics(
          liveRegion: true,
          child: Material(
            color: color,
            shape: shape,
            elevation: 6,
            child: Padding(padding: const EdgeInsets.all(14), child: content),
          ),
        ),
      ),
    );
    _banner = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
    Future<void>.delayed(duration, () => _removeBanner(entry));
  }

  static void _removeBanner(OverlayEntry? entry) {
    if (entry == null || entry != _banner) return;
    _banner = null;
    entry.remove();
  }
}
