import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/bloc/sync_cubit.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/fcm_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';

Future<void> showSettingsSheet(BuildContext context) => showHiveSheet<void>(
      context,
      builder: (sheetContext) => _SettingsSheet(
        onOpen: (route) {
          Navigator.of(sheetContext).pop();
          context.push(route);
        },
      ),
    );

class _SettingsSheet extends StatelessWidget {
  final ValueChanged<String> onOpen;
  const _SettingsSheet({required this.onOpen});

  Future<void> _testNotification(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    try {
      await FcmService.showTestNotification(
        title: l10n.testNotificationTitle,
        body: l10n.testNotificationBody,
      );
    } catch (_) {
      if (context.mounted) {
        MySnackBar.showError(context, l10n.notificationTestFailed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final themeMode = context.watch<ThemeCubit>().state;
    final locale = context.watch<LocaleCubit>().state;
    final sync = context.watch<SyncCubit>().state;

    Widget tile({
      required IconData icon,
      required String title,
      String? subtitle,
      Widget? trailing,
      VoidCallback? onTap,
    }) =>
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, color: context.accentText),
          title: Text(title, style: text.titleSmall),
          subtitle:
              subtitle == null ? null : Text(subtitle, style: text.bodySmall),
          trailing: trailing ?? const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.settingsTitle, style: text.titleLarge),
        const SizedBox(height: 8),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          secondary: Icon(
            context.isDark ? Icons.wb_sunny_rounded : Icons.dark_mode_rounded,
            color: context.accentText,
          ),
          title: Text(l10n.darkAppearance, style: text.titleSmall),
          subtitle: Text(
            themeMode == ThemeMode.dark ? l10n.darkMode : l10n.lightMode,
            style: text.bodySmall,
          ),
          activeThumbColor: AppColors.honey,
          value: themeMode == ThemeMode.dark,
          onChanged: (_) => context.read<ThemeCubit>().toggleTheme(),
        ),
        tile(
          icon: Icons.workspace_premium_outlined,
          title: l10n.packagesSettings,
          subtitle: l10n.packagesSettingsHelp,
          onTap: () => onOpen(AppRoutes.packages),
        ),
        tile(
          icon: Icons.sync_rounded,
          title: l10n.syncWithCloud,
          subtitle: switch (sync.status) {
            AsyncStatus.loading => l10n.syncing,
            AsyncStatus.failure => l10n.offlineOrPendingSync,
            AsyncStatus.success when sync.lastSyncedAt != null =>
              '${l10n.connected} · ${relativeDate(context, sync.lastSyncedAt)}',
            _ => null,
          },
          trailing: TextButton(
            onPressed: sync.status.isLoading
                ? null
                : () => context.read<SyncCubit>().syncNow(),
            child: Text(l10n.syncButton),
          ),
        ),
        tile(
          icon: Icons.notifications_active_outlined,
          title: l10n.testNotification,
          subtitle: l10n.testNotificationHelp,
          trailing: IconButton(
            tooltip: l10n.testNotification,
            icon: const Icon(Icons.send_rounded),
            onPressed: () => _testNotification(context),
          ),
        ),
        const Divider(height: 20),
        Text(l10n.languageLabel, style: text.titleSmall),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (code, label) in [
              ('en', l10n.languageEnglish),
              ('fr', l10n.languageFrench),
              ('ar', l10n.languageArabic),
            ])
              HiveChip(
                label: label,
                isSelected: locale.languageCode == code,
                onTap: () =>
                    context.read<LocaleCubit>().setLocale(Locale(code)),
              ),
          ],
        ),
        const Divider(height: 28),
        tile(
          icon: Icons.description_outlined,
          title: l10n.termsOfService,
          onTap: () => onOpen(AppRoutes.terms),
        ),
        tile(
          icon: Icons.privacy_tip_outlined,
          title: l10n.privacyPolicy,
          onTap: () => onOpen(AppRoutes.privacy),
        ),
      ],
    );
  }
}
