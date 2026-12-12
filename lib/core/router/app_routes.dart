import '../models/library_entry_model.dart';

/// Centralized route path constants for BookHive MVP.
class AppRoutes {
  const AppRoutes._();

  // Auth
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String signUp = '/signup';
  static const String authCallback = '/login-callback';

  // Bottom-nav root tabs
  static const String home = '/home';
  static const String discover = '/discover';
  static const String store = '/store';
  static const String community = '/community';
  static const String profile = '/profile';

  // Filters, Notifications, User Info, Your Posts
  static const String discoverFilters = '/discover/filters';
  static const String storeFilters = '/store/filters';
  static const String notifications = '/notifications';
  static const String yourPosts = '/profile/posts';
  static const String myGoals = '/profile/goals';
  static const String editGoal = '/profile/goals/edit/:id';
  static String editGoalPath(String bookId) => '/profile/goals/edit/$bookId';

  static const String userInfo = '/user/:id';
  static String userInfoPath(String id) => '/user/$id';

  // Detail & sub-flows
  static const String bookDetails = '/book/:id';
  static String bookDetailsPath(String id) => '/book/$id';

  static const String listingDetails = '/listing/:id';
  static String listingDetailsPath(String id) => '/listing/$id';

  static const String myStore = '/my-store';
  static const String addListing = '/add-listing';
  static const String manageListing = '/manage-listing/:id';
  static String manageListingPath(String id) => '/manage-listing/$id';

  // Library routes
  static const String myLibrary = '/my-library';
  static const String libraryShelf = '/my-library/shelf/:status';
  static String libraryShelfPath(ReadingStatus status) =>
      '/my-library/shelf/${status.name}';

  static const String readingCompanion = '/my-library/book/:id';
  static String readingCompanionPath(String bookId) =>
      '/my-library/book/$bookId';
}
