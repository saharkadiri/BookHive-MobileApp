import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_theme.dart';
import '../../features/ads/presentation/screens/ad_form_screen.dart';
import '../../features/ads/presentation/screens/my_ads_screen.dart';
import '../../features/auth/presentation/screens/auth_callback_screen.dart';
import '../../features/auth/presentation/screens/email_sent_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/legal_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/community/presentation/screens/community_feed_screen.dart';
import '../../features/community/presentation/screens/post_details_screen.dart';
import '../../features/discovery/presentation/screens/book_details_screen.dart';
import '../../features/discovery/presentation/screens/discover_filters_screen.dart';
import '../../features/discovery/presentation/screens/discover_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/library/presentation/screens/library_shelf_grid_screen.dart';
import '../../features/library/presentation/screens/my_library_screen.dart';
import '../../features/library/presentation/screens/my_notes_screen.dart';
import '../../features/library/presentation/screens/reading_companion_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/premium/presentation/screens/package_pricing_screen.dart';
import '../../features/premium/presentation/screens/packages_screen.dart';
import '../../features/profile/presentation/screens/edit_goal_screen.dart';
import '../../features/profile/presentation/screens/my_goals_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/user_info_screen.dart';
import '../../features/profile/presentation/screens/your_posts_screen.dart';
import '../../features/store/presentation/screens/add_listing_screen.dart';
import '../../features/store/presentation/screens/exchange_proposal_screen.dart';
import '../../features/store/presentation/screens/exchange_proposals_screen.dart';
import '../../features/store/presentation/screens/listing_details_screen.dart';
import '../../features/store/presentation/screens/manage_listing_screen.dart';
import '../../features/store/presentation/screens/my_store_screen.dart';
import '../../features/store/presentation/screens/propose_exchange_screen.dart';
import '../../features/store/presentation/screens/store_browse_screen.dart';
import '../../features/store/presentation/screens/store_filters_screen.dart';
import '../../features/store/presentation/screens/storefront_screen.dart';
import '../../l10n/app_localizations.dart';
import '../models/library_entry_model.dart';
import '../models/package_model.dart';
import '../services/service_locator.dart';
import '../theme/app_colors.dart';
import 'app_routes.dart';

class AppRouter {
  AppRouter._();

  static final GlobalKey<NavigatorState> _rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');

  static String? _waitingLink;

  static String? takeWaitingLink() {
    final link = _waitingLink;
    _waitingLink = null;
    return link;
  }

  static GoRouter createRouter({required bool initiallyLoggedIn}) {
    return GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: initiallyLoggedIn ? AppRoutes.home : AppRoutes.welcome,
      redirect: (_, state) {
        final path = state.uri.path;
        if (ServiceLocator.isAuthenticated || AppRoutes.public.contains(path)) {
          return null;
        }
        if (path.startsWith('/post/')) _waitingLink = path;
        return AppRoutes.welcome;
      },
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
          builder: (_, state) => LoginScreen(
            initialEmail: state.uri.queryParameters['email'] ?? '',
          ),
        ),
        GoRoute(
          path: AppRoutes.signUp,
          builder: (_, __) => const SignUpScreen(),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (_, state) => ForgotPasswordScreen(
            initialEmail: state.uri.queryParameters['email'] ?? '',
          ),
        ),
        GoRoute(
          path: AppRoutes.emailSent,
          builder: (_, state) =>
              EmailSentScreen(email: state.extra as String? ?? ''),
        ),
        GoRoute(
          path: AppRoutes.resetPassword,
          builder: (_, __) => const ResetPasswordScreen(),
        ),
        GoRoute(
          path: AppRoutes.terms,
          builder: (_, __) => const LegalScreen(page: LegalPage.terms),
        ),
        GoRoute(
          path: AppRoutes.privacy,
          builder: (_, __) => const LegalScreen(page: LegalPage.privacy),
        ),
        GoRoute(
          path: AppRoutes.packages,
          builder: (_, state) => _BackToHome(
            child: PackagesScreen(
              isWelcome: state.uri.queryParameters.containsKey('welcome'),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.packagePricing,
          builder: (_, state) => PackagePricingScreen(
            package: BookHivePackage.values
                    .asNameMap()[state.pathParameters['package']] ??
                BookHivePackage.basic,
          ),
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
        ShellRoute(
          parentNavigatorKey: _rootNavigatorKey,
          builder: (_, state, child) =>
              _DetailsShell(path: state.uri.path, child: child),
          routes: [
            GoRoute(
              path: AppRoutes.postDetails,
              builder: (_, state) =>
                  PostDetailsScreen(postId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: AppRoutes.storefront,
              builder: (_, state) =>
                  StorefrontScreen(sellerId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: AppRoutes.proposeExchange,
              builder: (_, state) =>
                  ProposeExchangeScreen(listingId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: AppRoutes.exchangeProposals,
              builder: (_, __) => const ExchangeProposalsScreen(),
            ),
            GoRoute(
              path: AppRoutes.exchangeProposal,
              builder: (_, state) => ExchangeProposalScreen(
                  proposalId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: AppRoutes.myNotes,
              builder: (_, __) => const MyNotesScreen(),
            ),
            GoRoute(
              path: AppRoutes.discoverFilters,
              builder: (_, __) => const DiscoverFiltersScreen(),
            ),
            GoRoute(
              path: AppRoutes.storeFilters,
              builder: (_, __) => const StoreFiltersScreen(),
            ),
            GoRoute(
              path: AppRoutes.notifications,
              builder: (_, __) => const NotificationsScreen(),
            ),
            GoRoute(
              path: AppRoutes.yourPosts,
              builder: (_, __) => const YourPostsScreen(),
            ),
            GoRoute(
              path: AppRoutes.myGoals,
              builder: (_, __) => const MyGoalsScreen(),
            ),
            GoRoute(
              path: AppRoutes.editGoal,
              builder: (_, state) =>
                  EditGoalScreen(bookId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: AppRoutes.userInfo,
              builder: (_, state) =>
                  UserInfoScreen(userId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: AppRoutes.bookDetails,
              builder: (_, state) =>
                  BookDetailsScreen(bookId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: AppRoutes.listingDetails,
              builder: (_, state) =>
                  ListingDetailsScreen(listingId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: AppRoutes.myStore,
              builder: (_, __) => const MyStoreScreen(),
            ),
            GoRoute(
              path: AppRoutes.myAds,
              builder: (_, __) => const MyAdsScreen(),
            ),
            GoRoute(
              path: AppRoutes.createAd,
              builder: (_, __) => const AdFormScreen(),
            ),
            GoRoute(
              path: AppRoutes.editAd,
              builder: (_, state) =>
                  AdFormScreen(adId: state.pathParameters['id']),
            ),
            GoRoute(
              path: AppRoutes.addListing,
              builder: (_, state) => AddListingScreen(
                isExchange: state.uri.queryParameters['type'] == 'exchange',
              ),
            ),
            GoRoute(
              path: AppRoutes.manageListing,
              builder: (_, state) =>
                  ManageListingScreen(listingId: state.pathParameters['id']!),
            ),
            GoRoute(
              path: AppRoutes.myLibrary,
              builder: (_, __) => const MyLibraryScreen(),
            ),
            GoRoute(
              path: AppRoutes.libraryShelf,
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
              builder: (_, state) =>
                  ReadingCompanionScreen(bookId: state.pathParameters['id']!),
            ),
          ],
        ),
      ],
    );
  }
}

class _BookHiveNavShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const _BookHiveNavShell({required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) navigationShell.goBranch(0);
      },
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: _HiveNavBar(
          currentIndex: navigationShell.currentIndex,
          onTap: (index) => navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          ),
        ),
      ),
    );
  }
}

class _BackToHome extends StatelessWidget {
  final Widget child;
  const _BackToHome({required this.child});

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: Navigator.of(context).canPop(),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.go(AppRoutes.home);
        },
        child: child,
      );
}

class _DetailsShell extends StatelessWidget {
  static const _tabs = [
    AppRoutes.home,
    AppRoutes.discover,
    AppRoutes.store,
    AppRoutes.community,
    AppRoutes.profile,
  ];

  final String path;
  final Widget child;
  const _DetailsShell({required this.path, required this.child});

  int get _currentIndex => switch (Uri.parse(path).pathSegments.firstOrNull) {
        'store' ||
        'my-store' ||
        'my-ads' ||
        'storefront' ||
        'listing' ||
        'add-listing' ||
        'manage-listing' ||
        'exchange' =>
          2,
        'post' || 'notifications' => 3,
        'profile' || 'my-library' => 4,
        _ => 1,
      };

  @override
  Widget build(BuildContext context) {
    return _BackToHome(
      child: Scaffold(
        body: child,
        bottomNavigationBar: _HiveNavBar(
          currentIndex: _currentIndex,
          onTap: (index) => context.go(_tabs[index]),
        ),
      ),
    );
  }
}

class _HiveNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _HiveNavBar({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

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

    return Container(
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
                  onTap: () => onTap(i),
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
                          textScaler: MediaQuery.textScalerOf(context)
                              .clamp(maxScaleFactor: 1.2),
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
    );
  }
}
