import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/logic/auth_bloc.dart';
import '../../features/notifications/logic/notifications_bloc.dart';
import '../../l10n/app_localizations.dart';
import '../router/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/theme_cubit.dart';
import 'bookhive_artwork.dart';

class HiveAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final bool showBack;
  final bool showBrand;
  final bool isProfilePage;
  final bool isNotificationsPage;
  final VoidCallback? onBack;
  final VoidCallback? onSettingsTap;
  final List<Widget>? extraActions;

  const HiveAppBar({
    super.key,
    this.title,
    this.showBack = false,
    this.showBrand = true,
    this.isProfilePage = false,
    this.isNotificationsPage = false,
    this.onBack,
    this.onSettingsTap,
    this.extraActions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  Widget build(BuildContext context) {
    final unreadCount = context.select(
      (NotificationsBloc b) => b.state.unreadCount,
    );
    final l10n = AppLocalizations.of(context);
    final user = context.select((AuthBloc b) => b.state.user);
    final avatarUrl = user?.avatarUrl ?? '';

    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: showBack ? 4 : 16,
      leading: showBack
          ? IconButton(
              icon: Icon(Icons.arrow_back_rounded, color: context.textPrimary),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              // Opened from a link or an alert, there is nothing to go back to.
              onPressed: onBack ??
                  () => context.canPop()
                      ? context.pop()
                      : context.go(AppRoutes.home),
            )
          : null,
      title: title != null
          ? Text(
              title!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppFonts.serif,
                fontFamilyFallback: const [AppFonts.arabic],
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            )
          : (showBrand && !showBack ? const BookHiveBrandMark() : null),
      actions: [
        if (extraActions != null) ...extraActions!,
        _NotificationBellButton(
          unreadCount: unreadCount,
          isActive: isNotificationsPage,
          onTap: () {
            if (!isNotificationsPage) {
              context.push(AppRoutes.notifications);
            }
          },
        ),
        const SizedBox(width: 8),
        if (isProfilePage) ...[
          if (onSettingsTap != null) ...[
            Tooltip(
              message: l10n.settingsTitle,
              child: InkWell(
                onTap: onSettingsTap,
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.cardColor,
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Icon(
                    Icons.settings_outlined,
                    size: 19,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Tooltip(
              message: context.isDark ? l10n.lightMode : l10n.darkMode,
              child: InkWell(
                onTap: () => context.read<ThemeCubit>().toggleTheme(),
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.honeySoft,
                    border: Border.all(color: AppColors.honey, width: 1.5),
                  ),
                  child: Icon(
                    context.isDark
                        ? Icons.wb_sunny_rounded
                        : Icons.dark_mode_rounded,
                    size: 18,
                    color: AppColors.espresso,
                  ),
                ),
              ),
            ),
          ),
        ] else
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Tooltip(
              message: l10n.navProfile,
              child: InkWell(
                onTap: () => context.go(AppRoutes.profile),
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.honeySoft,
                    border: Border.all(color: AppColors.honey, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  clipBehavior: Clip.antiAlias,
                  child: avatarUrl.isNotEmpty
                      ? Image.network(
                          avatarUrl,
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.person_rounded, size: 18),
                        )
                      : Text(
                          user?.initials ?? 'BH',
                          style: const TextStyle(
                            color: AppColors.espresso,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NotificationBellButton extends StatelessWidget {
  final int unreadCount;
  final bool isActive;
  final VoidCallback onTap;

  const _NotificationBellButton({
    required this.unreadCount,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: AppLocalizations.of(context).notificationsTitle,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive
                    ? AppColors.honeySoft
                    : (context.isDark
                        ? AppColors.lightSurface
                        : context.cardColor),
                border: Border.all(
                  color: isActive ? AppColors.honey : context.borderColor,
                ),
              ),
              child: Icon(
                isActive
                    ? Icons.notifications_rounded
                    : Icons.notifications_none_rounded,
                size: 19,
                color: AppColors.espresso,
              ),
            ),
            if (unreadCount > 0)
              Positioned(
                right: 1,
                top: 1,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: AppColors.danger,
                    shape: BoxShape.circle,
                    border: Border.all(color: context.bgColor, width: 1.4),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
