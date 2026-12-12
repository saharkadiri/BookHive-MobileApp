import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/screens/auth_callback_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/community/presentation/screens/community_feed_screen.dart';
import '../../features/discovery/presentation/screens/book_details_screen.dart';
import '../../features/discovery/presentation/screens/discover_filters_screen.dart';
import '../../features/discovery/presentation/screens/discover_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/library/presentation/screens/library_shelf_grid_screen.dart';
import '../../features/library/presentation/screens/my_library_screen.dart';
import '../../features/library/presentation/screens/reading_companion_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/profile/presentation/screens/edit_goal_screen.dart';
import '../../features/profile/presentation/screens/my_goals_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/user_info_screen.dart';
import '../../features/profile/presentation/screens/your_posts_screen.dart';
import '../../features/store/presentation/screens/add_listing_screen.dart';
import '../../features/store/presentation/screens/listing_details_screen.dart';
import '../../features/store/presentation/screens/manage_listing_screen.dart';
import '../../features/store/presentation/screens/my_store_screen.dart';
import '../../features/store/presentation/screens/store_browse_screen.dart';
import '../../features/store/presentation/screens/store_filters_screen.dart';
import '../../l10n/app_localizations.dart';
import '../models/library_entry_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_routes.dart';

class AppRouter {
  AppRouter._();

  static final GlobalKey<NavigatorState> _rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');

  static GoRouter createRouter({required bool initiallyLoggedIn}) {
    return GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: initiallyLoggedIn ? AppRoutes.home : AppRoutes.welcome,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, state) => AuthCallbackScreen(
            errorMessage: state.uri.queryParameters['error_description'] ??
                state.uri.queryParameters['error'],
          ),
        ),
        GoRoute(
          path: AppRoutes.authCallback,
          builder: (_, state) => AuthCallbackScreen(
            errorMessage: state.uri.queryParameters['error_description'] ??
                state.uri.queryParameters['error'],
          ),
        ),
        GoRoute(
          path: AppRoutes.welcome,
          builder: (_, __) => const WelcomeScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, __) => const LoginScreen(),
        ),
        GoRoute(
          path: AppRoutes.signUp,
          builder: (_, __) => const SignUpScreen(),
        ),

        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              _BookHiveNavShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.home,
                  builder: (_, __) => const HomeScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.discover,
                  builder: (_, __) => const DiscoverScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.store,
                  builder: (_, __) => const StoreBrowseScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.community,
                  builder: (_, __) => const CommunityFeedScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.profile,
                  builder: (_, __) => const ProfileScreen(),
                ),
              ],
            ),
          ],
        ),

        GoRoute(
          path: AppRoutes.discoverFilters,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, __) => const DiscoverFiltersScreen(),
        ),
        GoRoute(
          path: AppRoutes.storeFilters,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, __) => const StoreFiltersScreen(),
        ),
        GoRoute(
          path: AppRoutes.notifications,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, __) => const NotificationsScreen(),
        ),
        GoRoute(
          path: AppRoutes.yourPosts,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, __) => const YourPostsScreen(),
        ),
        GoRoute(
          path: AppRoutes.myGoals,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, __) => const MyGoalsScreen(),
        ),
        GoRoute(
          path: AppRoutes.editGoal,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) =>
              EditGoalScreen(bookId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: AppRoutes.userInfo,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) =>
              UserInfoScreen(userId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: AppRoutes.bookDetails,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) =>
              BookDetailsScreen(bookId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: AppRoutes.listingDetails,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) =>
              ListingDetailsScreen(listingId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: AppRoutes.myStore,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, __) => const MyStoreScreen(),
        ),
        GoRoute(
          path: AppRoutes.addListing,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) => AddListingScreen(
            isExchange: state.uri.queryParameters['type'] == 'exchange',
          ),
        ),
        GoRoute(
          path: AppRoutes.manageListing,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) =>
              ManageListingScreen(listingId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: AppRoutes.myLibrary,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, __) => const MyLibraryScreen(),
        ),
        GoRoute(
          path: AppRoutes.libraryShelf,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) {
            final raw = state.pathParameters['status'];
            final shelf = ReadingStatus.values.firstWhere(
              (e) => e.name == raw,
              orElse: () => ReadingStatus.finished,
            );
            return LibraryShelfGridScreen(shelf: shelf);
          },
        ),
        GoRoute(
          path: AppRoutes.readingCompanion,
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state) =>
              ReadingCompanionScreen(bookId: state.pathParameters['id']!),
        ),
      ],
    );
  }
}

/// Custom BookHive 5-tab Bottom Navigation Bar with localized labels & honey accent.
class _BookHiveNavShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const _BookHiveNavShell({required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currentIndex = navigationShell.currentIndex;

    final tabs = [
      (Icons.home_outlined, Icons.home_rounded, l10n.navHome),
      (Icons.search_rounded, Icons.search_rounded, l10n.navSearch),
      (Icons.storefront_outlined, Icons.storefront_rounded, l10n.navStore),
      (
        Icons.chat_bubble_outline_rounded,
        Icons.chat_bubble_rounded,
        l10n.navCommunity
      ),
      (Icons.person_outline_rounded, Icons.person_rounded, l10n.navProfile),
    ];

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: context.cardColor,
          border: Border(top: BorderSide(color: context.borderColor)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: List.generate(tabs.length, (i) {
                final active = i == currentIndex;
                final tab = tabs[i];
                return Expanded(
                  child: InkWell(
                    onTap: () => navigationShell.goBranch(
                      i,
                      initialLocation: i == currentIndex,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: active ? 26 : 0,
                          height: 3,
                          margin: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(
                            color: AppColors.honey,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        Icon(
                          active ? tab.$2 : tab.$1,
                          size: 22,
                          color: active
                              ? (context.isDark
                                  ? AppColors.honey
                                  : AppColors.espresso)
                              : context.textSecondary,
                        ),
                        const SizedBox(height: 3),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Text(
                            tab.$3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                              color: active
                                  ? (context.isDark
                                      ? AppColors.honey
                                      : AppColors.espresso)
                                  : context.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
