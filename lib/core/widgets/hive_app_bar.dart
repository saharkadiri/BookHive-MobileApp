import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/logic/auth_bloc.dart';
import '../../features/notifications/logic/notifications_bloc.dart';
import '../router/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/theme_cubit.dart';
import 'bookhive_artwork.dart';

/// Unified BookHive Top AppBar:
/// - Standard pages: Notifications bell + Profile icon.
/// - Profile page (`isProfilePage: true`): Notifications bell + Dark mode toggle.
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
    final userInitials = context.select(
      (AuthBloc b) => b.state.user?.initials ?? 'LN',
    );

    return AppBar(
      automaticallyImplyLeading: false,
      titleSpacing: showBack ? 4 : 16,
      leading: showBack
          ? IconButton(
              icon: Icon(Icons.arrow_back_rounded, color: context.textPrimary),
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            )
          : null,
      title: title != null
          ? Text(
              title!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Georgia',
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            )
          : (showBrand ? const BookHiveBrandMark() : null),
      actions: [
        if (extraActions != null) ...extraActions!,
        // Notifications bell button (working on ALL pages)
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
              message: 'Settings',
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
          // Profile page: Dark mode icon right next to Notifications/Settings
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Tooltip(
              message: 'Toggle Light / Dark mode',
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
          // All other pages: Profile icon right next to Notifications
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Tooltip(
              message: 'Go to Profile',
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
                  child: Text(
                    userInitials,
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
      message: 'Notifications',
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
                color: isActive ? AppColors.honeySoft : context.cardColor,
                border: Border.all(
                  color: isActive ? AppColors.honey : context.borderColor,
                ),
              ),
              child: Icon(
                isActive
                    ? Icons.notifications_rounded
                    : Icons.notifications_none_rounded,
                size: 19,
                color: isActive ? AppColors.espresso : context.textPrimary,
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
