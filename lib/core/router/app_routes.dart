import '../models/library_entry_model.dart';
import '../models/package_model.dart';

class AppRoutes {
  const AppRoutes._();

  // Auth
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String signUp = '/signup';
  static const String authCallback = '/login-callback';
  static const String forgotPassword = '/forgot-password';
  static const String emailSent = '/email-sent';
  static const String resetPassword = '/reset-password';
  static const String terms = '/legal/terms';
  static const String privacy = '/legal/privacy';

  static const Set<String> public = {
    '/',
    welcome,
    login,
    signUp,
    authCallback,
    forgotPassword,
    emailSent,
    resetPassword,
    terms,
    privacy,
  };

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

  static const String postDetails = '/post/:id';
  static String postDetailsPath(String id) => '/post/$id';

  static String postLink(String id) => 'com.example.bookhive://app/post/$id';

  static const String userInfo = '/user/:id';
  static String userInfoPath(String id) => '/user/$id';

  // Detail & sub-flows
  static const String bookDetails = '/book/:id';
  static String bookDetailsPath(String id) => '/book/$id';

  static const String listingDetails = '/listing/:id';
  static String listingDetailsPath(String id) => '/listing/$id';

  static const String myStore = '/my-store';
  static const String addListing = '/add-listing';
  static const String addExchangeListing = '/add-listing?type=exchange';
  static const String manageListing = '/manage-listing/:id';
  static String manageListingPath(String id) => '/manage-listing/$id';

  static const String myAds = '/my-ads';
  static const String createAd = '/my-ads/new';
  static const String editAd = '/my-ads/edit/:id';
  static String editAdPath(String id) => '/my-ads/edit/$id';

  static const String storefront = '/storefront/:id';
  static String storefrontPath(String sellerId) => '/storefront/$sellerId';

  static const String proposeExchange = '/exchange/propose/:id';
  static String proposeExchangePath(String listingId) =>
      '/exchange/propose/$listingId';
  static const String exchangePublished = '/exchange/published/:id';
  static String exchangePublishedPath(String listingId) =>
      '/exchange/published/$listingId';
  static const String proposalSent = '/exchange/sent/:id';
  static String proposalSentPath(String id) => '/exchange/sent/$id';
  static const String exchangeProposals = '/exchange/proposals';
  static const String sentProposals = '/exchange/proposals?tab=sent';
  static const String exchangeProposal = '/exchange/proposals/:id';
  static String exchangeProposalPath(String id) => '/exchange/proposals/$id';

  static const String packages = '/packages';
  static const String packagesWelcome = '/packages?welcome=1';
  static const String packagePricing = '/packages/:package';
  static String packagePricingPath(BookHivePackage package) =>
      '/packages/${package.name}';

  // Library routes
  static const String myNotes = '/my-library/notes';
  static const String myLibrary = '/my-library';
  static const String libraryShelf = '/my-library/shelf/:status';
  static String libraryShelfPath(ReadingStatus status) =>
      '/my-library/shelf/${status.name}';

  static const String readingCompanion = '/my-library/book/:id';
  static String readingCompanionPath(String bookId) =>
      '/my-library/book/$bookId';
}
