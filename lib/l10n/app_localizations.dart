import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr')
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'BookHive'**
  String get appName;

  /// No description provided for @welcomeEyebrow.
  ///
  /// In en, this message translates to:
  /// **'A HOME FOR EVERY READER'**
  String get welcomeEyebrow;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to your\nhappy reading place.'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Discover your next story, share your favorites, and find your hive.'**
  String get welcomeSubtitle;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get createAccount;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Back to your hive.'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your next chapter is waiting. Log in to settle in.'**
  String get loginSubtitle;

  /// No description provided for @signupTitle.
  ///
  /// In en, this message translates to:
  /// **'A new chapter starts.'**
  String get signupTitle;

  /// No description provided for @signupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Join BookHive. There\'s a place for you here.'**
  String get signupSubtitle;

  /// No description provided for @safePlaceFooter.
  ///
  /// In en, this message translates to:
  /// **'A little hive. A safe place for your stories.'**
  String get safePlaceFooter;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navStore.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get navStore;

  /// No description provided for @navCommunity.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get navCommunity;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning, {name}'**
  String goodMorning(String name);

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Welcome back to the hive.'**
  String get homeGreeting;

  /// No description provided for @continueReading.
  ///
  /// In en, this message translates to:
  /// **'CONTINUE READING'**
  String get continueReading;

  /// No description provided for @startNextChapter.
  ///
  /// In en, this message translates to:
  /// **'Start your next chapter'**
  String get startNextChapter;

  /// No description provided for @startNextChapterSub.
  ///
  /// In en, this message translates to:
  /// **'Pick a book from the hive to track progress & notes.'**
  String get startNextChapterSub;

  /// No description provided for @freshFromHive.
  ///
  /// In en, this message translates to:
  /// **'Fresh from the hive'**
  String get freshFromHive;

  /// No description provided for @discoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discoverTitle;

  /// No description provided for @discoverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find books and fellow readers'**
  String get discoverSubtitle;

  /// No description provided for @searchBooksHint.
  ///
  /// In en, this message translates to:
  /// **'Title, author, ISBN...'**
  String get searchBooksHint;

  /// No description provided for @searchReadersHint.
  ///
  /// In en, this message translates to:
  /// **'Name or username...'**
  String get searchReadersHint;

  /// No description provided for @booksTab.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get booksTab;

  /// No description provided for @readersTab.
  ///
  /// In en, this message translates to:
  /// **'Readers'**
  String get readersTab;

  /// No description provided for @trendingNearYou.
  ///
  /// In en, this message translates to:
  /// **'Trending near you'**
  String get trendingNearYou;

  /// No description provided for @suggestedReaders.
  ///
  /// In en, this message translates to:
  /// **'Suggested readers'**
  String get suggestedReaders;

  /// No description provided for @storeTitle.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get storeTitle;

  /// No description provided for @storeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Give a well-loved book its next chapter.'**
  String get storeSubtitle;

  /// No description provided for @viewMyStore.
  ///
  /// In en, this message translates to:
  /// **'View My Store'**
  String get viewMyStore;

  /// No description provided for @searchStoreHint.
  ///
  /// In en, this message translates to:
  /// **'Search listed books or store owners'**
  String get searchStoreHint;

  /// No description provided for @allListings.
  ///
  /// In en, this message translates to:
  /// **'All listings'**
  String get allListings;

  /// No description provided for @forSale.
  ///
  /// In en, this message translates to:
  /// **'For sale'**
  String get forSale;

  /// No description provided for @forExchange.
  ///
  /// In en, this message translates to:
  /// **'For exchange'**
  String get forExchange;

  /// No description provided for @filtersLabel.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filtersLabel;

  /// No description provided for @fromTheHive.
  ///
  /// In en, this message translates to:
  /// **'From the hive'**
  String get fromTheHive;

  /// No description provided for @storeOwners.
  ///
  /// In en, this message translates to:
  /// **'Store owners'**
  String get storeOwners;

  /// No description provided for @communityTitle.
  ///
  /// In en, this message translates to:
  /// **'The hive'**
  String get communityTitle;

  /// No description provided for @communitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Readers talking, thinking and yapping'**
  String get communitySubtitle;

  /// No description provided for @shareWithHiveHint.
  ///
  /// In en, this message translates to:
  /// **'Share something with the hive...'**
  String get shareWithHiveHint;

  /// No description provided for @myLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'My Library'**
  String get myLibraryTitle;

  /// No description provided for @myLibrarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your reading life, shelf by shelf.'**
  String get myLibrarySubtitle;

  /// No description provided for @currentlyReading.
  ///
  /// In en, this message translates to:
  /// **'Currently Reading'**
  String get currentlyReading;

  /// No description provided for @finishedReading.
  ///
  /// In en, this message translates to:
  /// **'Finished Reading'**
  String get finishedReading;

  /// No description provided for @wantToRead.
  ///
  /// In en, this message translates to:
  /// **'Want to Read'**
  String get wantToRead;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all >'**
  String get seeAll;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @whatsBuzzing.
  ///
  /// In en, this message translates to:
  /// **'What\'s buzzing'**
  String get whatsBuzzing;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get markAllRead;

  /// No description provided for @todayLabel.
  ///
  /// In en, this message translates to:
  /// **'TODAY'**
  String get todayLabel;

  /// No description provided for @yesterdayLabel.
  ///
  /// In en, this message translates to:
  /// **'YESTERDAY'**
  String get yesterdayLabel;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @saveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get saveProfile;

  /// No description provided for @disconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnect;

  /// No description provided for @disconnectTitle.
  ///
  /// In en, this message translates to:
  /// **'Disconnect from BookHive?'**
  String get disconnectTitle;

  /// No description provided for @disconnectMessage.
  ///
  /// In en, this message translates to:
  /// **'You can sign back in anytime to access your library and store.'**
  String get disconnectMessage;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @deleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteLabel;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageFrench.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @confirmationEmailSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a confirmation email. Check your inbox and spam folder.'**
  String get confirmationEmailSent;

  /// No description provided for @resendConfirmationEmail.
  ///
  /// In en, this message translates to:
  /// **'Resend confirmation email'**
  String get resendConfirmationEmail;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get noNotifications;

  /// No description provided for @myGoals.
  ///
  /// In en, this message translates to:
  /// **'My Goals'**
  String get myGoals;

  /// No description provided for @myShop.
  ///
  /// In en, this message translates to:
  /// **'My Shop'**
  String get myShop;

  /// No description provided for @postsLabel.
  ///
  /// In en, this message translates to:
  /// **'Posts'**
  String get postsLabel;

  /// No description provided for @booksRead.
  ///
  /// In en, this message translates to:
  /// **'Books read'**
  String get booksRead;

  /// No description provided for @pagesLabel.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get pagesLabel;

  /// No description provided for @avgRating.
  ///
  /// In en, this message translates to:
  /// **'Avg rating'**
  String get avgRating;

  /// No description provided for @bookDetails.
  ///
  /// In en, this message translates to:
  /// **'Book details'**
  String get bookDetails;

  /// No description provided for @readingStatus.
  ///
  /// In en, this message translates to:
  /// **'Reading status'**
  String get readingStatus;

  /// No description provided for @updateProgress.
  ///
  /// In en, this message translates to:
  /// **'Update progress'**
  String get updateProgress;

  /// No description provided for @myNotes.
  ///
  /// In en, this message translates to:
  /// **'My notes'**
  String get myNotes;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// No description provided for @categoryForYou.
  ///
  /// In en, this message translates to:
  /// **'For you'**
  String get categoryForYou;

  /// No description provided for @categoryFiction.
  ///
  /// In en, this message translates to:
  /// **'Fiction'**
  String get categoryFiction;

  /// No description provided for @categoryRomance.
  ///
  /// In en, this message translates to:
  /// **'Romance'**
  String get categoryRomance;

  /// No description provided for @categoryMystery.
  ///
  /// In en, this message translates to:
  /// **'Mystery'**
  String get categoryMystery;

  /// No description provided for @categoryFantasy.
  ///
  /// In en, this message translates to:
  /// **'Fantasy'**
  String get categoryFantasy;

  /// No description provided for @categoryNonfiction.
  ///
  /// In en, this message translates to:
  /// **'Nonfiction'**
  String get categoryNonfiction;

  /// No description provided for @categoryContemporary.
  ///
  /// In en, this message translates to:
  /// **'Contemporary'**
  String get categoryContemporary;

  /// No description provided for @categoryHistorical.
  ///
  /// In en, this message translates to:
  /// **'Historical'**
  String get categoryHistorical;

  /// No description provided for @categorySatire.
  ///
  /// In en, this message translates to:
  /// **'Satire'**
  String get categorySatire;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @darkAppearance.
  ///
  /// In en, this message translates to:
  /// **'Dark appearance'**
  String get darkAppearance;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @lightMode.
  ///
  /// In en, this message translates to:
  /// **'Light mode'**
  String get lightMode;

  /// No description provided for @syncWithCloud.
  ///
  /// In en, this message translates to:
  /// **'Sync with BookHive cloud'**
  String get syncWithCloud;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncing;

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// No description provided for @offlineOrPendingSync.
  ///
  /// In en, this message translates to:
  /// **'Offline or pending sync'**
  String get offlineOrPendingSync;

  /// No description provided for @syncButton.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncButton;

  /// No description provided for @testNotification.
  ///
  /// In en, this message translates to:
  /// **'Send a test notification'**
  String get testNotification;

  /// No description provided for @testNotificationHelp.
  ///
  /// In en, this message translates to:
  /// **'Check that notifications appear on this device.'**
  String get testNotificationHelp;

  /// No description provided for @testNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'BookHive test'**
  String get testNotificationTitle;

  /// No description provided for @testNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Notifications are working on this device.'**
  String get testNotificationBody;

  /// No description provided for @notificationTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not show the test notification. Check notification permissions.'**
  String get notificationTestFailed;

  /// No description provided for @booksFinished.
  ///
  /// In en, this message translates to:
  /// **'books finished'**
  String get booksFinished;

  /// No description provided for @currentlyReadingCount.
  ///
  /// In en, this message translates to:
  /// **'currently reading'**
  String get currentlyReadingCount;

  /// No description provided for @finishedBooks.
  ///
  /// In en, this message translates to:
  /// **'finished books'**
  String get finishedBooks;

  /// No description provided for @readingAndSaved.
  ///
  /// In en, this message translates to:
  /// **'reading · {count} saved'**
  String readingAndSaved(String count);

  /// No description provided for @activeListings.
  ///
  /// In en, this message translates to:
  /// **'active listings'**
  String get activeListings;

  /// No description provided for @noSellerReviews.
  ///
  /// In en, this message translates to:
  /// **'No seller reviews yet'**
  String get noSellerReviews;

  /// No description provided for @communityPostsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your community posts will appear here once you share with the hive.'**
  String get communityPostsEmpty;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullNameLabel;

  /// No description provided for @bioLabel.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get bioLabel;

  /// No description provided for @phoneNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumberLabel;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated.'**
  String get profileUpdated;

  /// No description provided for @profileUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Profile update failed.'**
  String get profileUpdateFailed;

  /// No description provided for @profileImageUploaded.
  ///
  /// In en, this message translates to:
  /// **'Profile image uploaded.'**
  String get profileImageUploaded;

  /// No description provided for @profileImageUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Profile image upload failed.'**
  String get profileImageUploadFailed;

  /// No description provided for @chooseImageFormat.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPG, PNG, or WebP image.'**
  String get chooseImageFormat;

  /// No description provided for @likedYourPost.
  ///
  /// In en, this message translates to:
  /// **'liked your post.'**
  String get likedYourPost;

  /// No description provided for @earlierLabel.
  ///
  /// In en, this message translates to:
  /// **'EARLIER'**
  String get earlierLabel;

  /// No description provided for @tagBookOptional.
  ///
  /// In en, this message translates to:
  /// **'Tag a book (optional)'**
  String get tagBookOptional;

  /// No description provided for @noBookTagged.
  ///
  /// In en, this message translates to:
  /// **'No book tagged'**
  String get noBookTagged;

  /// No description provided for @manageListing.
  ///
  /// In en, this message translates to:
  /// **'Manage listing'**
  String get manageListing;

  /// No description provided for @listingNotFound.
  ///
  /// In en, this message translates to:
  /// **'Listing not found.'**
  String get listingNotFound;

  /// No description provided for @storeFiltersTitle.
  ///
  /// In en, this message translates to:
  /// **'Store filters'**
  String get storeFiltersTitle;

  /// No description provided for @recentFeedback.
  ///
  /// In en, this message translates to:
  /// **'Recent feedback'**
  String get recentFeedback;

  /// No description provided for @noFeedbackComments.
  ///
  /// In en, this message translates to:
  /// **'No feedback comments yet.'**
  String get noFeedbackComments;

  /// No description provided for @postReview.
  ///
  /// In en, this message translates to:
  /// **'Post review'**
  String get postReview;

  /// No description provided for @noBookReviews.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet. Be the first reader to share your thoughts!'**
  String get noBookReviews;

  /// No description provided for @noBooksInProgress.
  ///
  /// In en, this message translates to:
  /// **'No books in progress yet. Tap \"I am reading\" on any book.'**
  String get noBooksInProgress;

  /// No description provided for @viewBookDetails.
  ///
  /// In en, this message translates to:
  /// **'View book details'**
  String get viewBookDetails;

  /// No description provided for @filtersTitle.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filtersTitle;

  /// No description provided for @filterGenre.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get filterGenre;

  /// No description provided for @filterLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get filterLanguage;

  /// No description provided for @filterMinimumRating.
  ///
  /// In en, this message translates to:
  /// **'Minimum rating'**
  String get filterMinimumRating;

  /// No description provided for @filterForSaleOnly.
  ///
  /// In en, this message translates to:
  /// **'For sale only'**
  String get filterForSaleOnly;

  /// No description provided for @filterShowListings.
  ///
  /// In en, this message translates to:
  /// **'Show listings available for purchase'**
  String get filterShowListings;

  /// No description provided for @filterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get filterReset;

  /// No description provided for @filterShowBooks.
  ///
  /// In en, this message translates to:
  /// **'Show books'**
  String get filterShowBooks;

  /// No description provided for @filterAllGenres.
  ///
  /// In en, this message translates to:
  /// **'All genres'**
  String get filterAllGenres;

  /// No description provided for @filterAllLanguages.
  ///
  /// In en, this message translates to:
  /// **'All languages'**
  String get filterAllLanguages;

  /// No description provided for @filterAnyRating.
  ///
  /// In en, this message translates to:
  /// **'Any rating'**
  String get filterAnyRating;

  /// No description provided for @filterListingType.
  ///
  /// In en, this message translates to:
  /// **'Listing type'**
  String get filterListingType;

  /// No description provided for @filterCategoryGenre.
  ///
  /// In en, this message translates to:
  /// **'Category / genre'**
  String get filterCategoryGenre;

  /// No description provided for @filterBookCondition.
  ///
  /// In en, this message translates to:
  /// **'Book condition'**
  String get filterBookCondition;

  /// No description provided for @filterPriceRange.
  ///
  /// In en, this message translates to:
  /// **'Price range · sale listings only'**
  String get filterPriceRange;

  /// No description provided for @filterExchangeNoPrice.
  ///
  /// In en, this message translates to:
  /// **'Exchange listings don\'t have a price.'**
  String get filterExchangeNoPrice;

  /// No description provided for @filterShowMatchingListings.
  ///
  /// In en, this message translates to:
  /// **'Show matching listings'**
  String get filterShowMatchingListings;

  /// No description provided for @filterResetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get filterResetFilters;

  /// No description provided for @filterFindRightBook.
  ///
  /// In en, this message translates to:
  /// **'Find the right book, in the right condition.'**
  String get filterFindRightBook;

  /// No description provided for @filterMin.
  ///
  /// In en, this message translates to:
  /// **'Min'**
  String get filterMin;

  /// No description provided for @filterMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get filterMax;

  /// No description provided for @noBooksYetTitle.
  ///
  /// In en, this message translates to:
  /// **'No books just yet'**
  String get noBooksYetTitle;

  /// No description provided for @noBooksYetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try another title or author. There\'s a new story waiting to find you.'**
  String get noBooksYetSubtitle;

  /// No description provided for @spoilerReveal.
  ///
  /// In en, this message translates to:
  /// **'Spoiler blurred · Tap to reveal'**
  String get spoilerReveal;

  /// No description provided for @addPostTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a post'**
  String get addPostTitle;

  /// No description provided for @postSharingHive.
  ///
  /// In en, this message translates to:
  /// **'Sharing with the hive'**
  String get postSharingHive;

  /// No description provided for @postWhatsMind.
  ///
  /// In en, this message translates to:
  /// **'What\'s on your mind?'**
  String get postWhatsMind;

  /// No description provided for @postBlurSpoiler.
  ///
  /// In en, this message translates to:
  /// **'Blur as spoiler'**
  String get postBlurSpoiler;

  /// No description provided for @postSpoilerHelp.
  ///
  /// In en, this message translates to:
  /// **'Keep the hive spoiler-free — readers tap to reveal.'**
  String get postSpoilerHelp;

  /// No description provided for @postSubmit.
  ///
  /// In en, this message translates to:
  /// **'Post to the hive'**
  String get postSubmit;

  /// No description provided for @postSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get postSaveChanges;

  /// No description provided for @goalsHeadline.
  ///
  /// In en, this message translates to:
  /// **'A little closer, every chapter.'**
  String get goalsHeadline;

  /// No description provided for @goalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set your pace. Make room for your next great read.'**
  String get goalsSubtitle;

  /// No description provided for @goalsThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get goalsThisYear;

  /// No description provided for @goalsThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get goalsThisMonth;

  /// No description provided for @goalsFinishBy.
  ///
  /// In en, this message translates to:
  /// **'Finish a book by...'**
  String get goalsFinishBy;

  /// No description provided for @goalsFinishLine.
  ///
  /// In en, this message translates to:
  /// **'Give your current reads a little finish line.'**
  String get goalsFinishLine;

  /// No description provided for @goalsNoCurrentBooks.
  ///
  /// In en, this message translates to:
  /// **'No books currently reading'**
  String get goalsNoCurrentBooks;

  /// No description provided for @goalsMarkReading.
  ///
  /// In en, this message translates to:
  /// **'Mark a book as Currently Reading in Discover or My Library to give it a finish-by date.'**
  String get goalsMarkReading;

  /// No description provided for @goalsOpenLibrary.
  ///
  /// In en, this message translates to:
  /// **'Open My Library'**
  String get goalsOpenLibrary;

  /// No description provided for @goalsSavedNote.
  ///
  /// In en, this message translates to:
  /// **'Saves your book targets and finish-by dates.'**
  String get goalsSavedNote;

  /// No description provided for @goalsReadBooks.
  ///
  /// In en, this message translates to:
  /// **'I want to read\nbooks'**
  String get goalsReadBooks;

  /// No description provided for @goalsCompleted.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {target} books read'**
  String goalsCompleted(int completed, int target);

  /// No description provided for @goalsTarget.
  ///
  /// In en, this message translates to:
  /// **'Target {target}'**
  String goalsTarget(int target);

  /// No description provided for @goalsSetYearly.
  ///
  /// In en, this message translates to:
  /// **'Tap + to set a yearly reading goal'**
  String get goalsSetYearly;

  /// No description provided for @goalsSetMonthly.
  ///
  /// In en, this message translates to:
  /// **'Tap + to set a monthly reading goal'**
  String get goalsSetMonthly;

  /// No description provided for @goalsYearReached.
  ///
  /// In en, this message translates to:
  /// **'Yearly goal reached for {year}!'**
  String goalsYearReached(int year);

  /// No description provided for @goalsMonthReached.
  ///
  /// In en, this message translates to:
  /// **'Monthly goal reached for {month}!'**
  String goalsMonthReached(String month);

  /// No description provided for @goalsYearRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count} more books by 31 Dec {year}'**
  String goalsYearRemaining(int count, int year);

  /// No description provided for @goalsMonthRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count} more books by {day} {month} {year}'**
  String goalsMonthRemaining(int count, int day, String month, int year);

  /// No description provided for @communityEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No posts yet'**
  String get communityEmptyTitle;

  /// No description provided for @communityEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Be the first to share something with the hive.'**
  String get communityEmptySubtitle;

  /// No description provided for @bookNotFound.
  ///
  /// In en, this message translates to:
  /// **'Book not found.'**
  String get bookNotFound;

  /// No description provided for @readingCurrentPage.
  ///
  /// In en, this message translates to:
  /// **'Current page'**
  String get readingCurrentPage;

  /// No description provided for @readingOutOf.
  ///
  /// In en, this message translates to:
  /// **'out of'**
  String get readingOutOf;

  /// No description provided for @readingPages.
  ///
  /// In en, this message translates to:
  /// **'pages'**
  String get readingPages;

  /// No description provided for @readingPageHint.
  ///
  /// In en, this message translates to:
  /// **'Slide or enter the page you reached'**
  String get readingPageHint;

  /// No description provided for @starsLabel.
  ///
  /// In en, this message translates to:
  /// **'stars'**
  String get starsLabel;

  /// No description provided for @byAuthor.
  ///
  /// In en, this message translates to:
  /// **'by {author}'**
  String byAuthor(String author);

  /// No description provided for @bookMetadata.
  ///
  /// In en, this message translates to:
  /// **'{year} · {genre} · {pages} pages'**
  String bookMetadata(int year, String genre, int pages);

  /// No description provided for @bookRatings.
  ///
  /// In en, this message translates to:
  /// **'Book ratings'**
  String get bookRatings;

  /// No description provided for @ratingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} ratings'**
  String ratingCount(int count);

  /// No description provided for @outOfFive.
  ///
  /// In en, this message translates to:
  /// **'out of 5'**
  String get outOfFive;

  /// No description provided for @rateBook.
  ///
  /// In en, this message translates to:
  /// **'Rate this book'**
  String get rateBook;

  /// No description provided for @yourRatingSaved.
  ///
  /// In en, this message translates to:
  /// **'Your rating: {rating} / 5 (saved instantly)'**
  String yourRatingSaved(int rating);

  /// No description provided for @tapStarToRate.
  ///
  /// In en, this message translates to:
  /// **'Tap a star to rate this book'**
  String get tapStarToRate;

  /// No description provided for @sellersCount.
  ///
  /// In en, this message translates to:
  /// **'Sellers ({count})'**
  String sellersCount(int count);

  /// No description provided for @availableFromPrice.
  ///
  /// In en, this message translates to:
  /// **'Available from {price} DA'**
  String availableFromPrice(int price);

  /// No description provided for @noActiveListings.
  ///
  /// In en, this message translates to:
  /// **'No active listings yet'**
  String get noActiveListings;

  /// No description provided for @noOneSellingCopy.
  ///
  /// In en, this message translates to:
  /// **'Nobody is selling this copy yet. List yours in My Store!'**
  String get noOneSellingCopy;

  /// No description provided for @sellerDeliveryNote.
  ///
  /// In en, this message translates to:
  /// **'Delivery or pickup arranged with each seller.'**
  String get sellerDeliveryNote;

  /// No description provided for @commentsAboutBook.
  ///
  /// In en, this message translates to:
  /// **'Comments about the book'**
  String get commentsAboutBook;

  /// No description provided for @rateAndComment.
  ///
  /// In en, this message translates to:
  /// **'Rate & comment'**
  String get rateAndComment;

  /// No description provided for @reviewHint.
  ///
  /// In en, this message translates to:
  /// **'Share your honest thoughts about this book...'**
  String get reviewHint;

  /// No description provided for @statusReading.
  ///
  /// In en, this message translates to:
  /// **'I am reading'**
  String get statusReading;

  /// No description provided for @statusFinished.
  ///
  /// In en, this message translates to:
  /// **'I read'**
  String get statusFinished;

  /// No description provided for @statusWantToRead.
  ///
  /// In en, this message translates to:
  /// **'Want to read'**
  String get statusWantToRead;

  /// No description provided for @shelfCurrentlyReading.
  ///
  /// In en, this message translates to:
  /// **'Currently Reading'**
  String get shelfCurrentlyReading;

  /// No description provided for @shelfFinishedReading.
  ///
  /// In en, this message translates to:
  /// **'Finished Reading'**
  String get shelfFinishedReading;

  /// No description provided for @shelfWantToRead.
  ///
  /// In en, this message translates to:
  /// **'Want to Read'**
  String get shelfWantToRead;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @editPost.
  ///
  /// In en, this message translates to:
  /// **'Edit post'**
  String get editPost;

  /// No description provided for @deletePost.
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get deletePost;

  /// No description provided for @hidePost.
  ///
  /// In en, this message translates to:
  /// **'Hide post'**
  String get hidePost;

  /// No description provided for @reportPost.
  ///
  /// In en, this message translates to:
  /// **'Report post'**
  String get reportPost;

  /// No description provided for @postLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Post link copied to clipboard'**
  String get postLinkCopied;

  /// No description provided for @postHidden.
  ///
  /// In en, this message translates to:
  /// **'Post hidden from your feed'**
  String get postHidden;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @deletePostQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete post?'**
  String get deletePostQuestion;

  /// No description provided for @deletePostWarning.
  ///
  /// In en, this message translates to:
  /// **'Your post will be permanently deleted from the hive. This can\'t be undone.'**
  String get deletePostWarning;

  /// No description provided for @deletePostConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete post'**
  String get deletePostConfirm;

  /// No description provided for @couldNotDeletePost.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the post.'**
  String get couldNotDeletePost;

  /// No description provided for @reportPostQuestion.
  ///
  /// In en, this message translates to:
  /// **'Why are you reporting this post? It will also be hidden from your feed.'**
  String get reportPostQuestion;

  /// No description provided for @reportUnmarkedSpoiler.
  ///
  /// In en, this message translates to:
  /// **'Unmarked plot spoiler'**
  String get reportUnmarkedSpoiler;

  /// No description provided for @reportSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam or self-promotion'**
  String get reportSpam;

  /// No description provided for @reportHarassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment or disrespectful comment'**
  String get reportHarassment;

  /// No description provided for @reportFakeListing.
  ///
  /// In en, this message translates to:
  /// **'Fake or misleading listing'**
  String get reportFakeListing;

  /// No description provided for @postHiddenReportNotice.
  ///
  /// In en, this message translates to:
  /// **'Post hidden from your feed. Reports are not stored yet.'**
  String get postHiddenReportNotice;

  /// No description provided for @bookCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get bookCompleted;

  /// No description provided for @bookInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get bookInProgress;

  /// No description provided for @bookFinishedDate.
  ///
  /// In en, this message translates to:
  /// **'Finished · {date}'**
  String bookFinishedDate(String date);

  /// No description provided for @statusChanged.
  ///
  /// In en, this message translates to:
  /// **'Status changed to \"{status}\"'**
  String statusChanged(String status);

  /// No description provided for @postDeletedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Post deleted.'**
  String get postDeletedSuccess;

  /// No description provided for @finishedRecently.
  ///
  /// In en, this message translates to:
  /// **'Finished recently'**
  String get finishedRecently;

  /// No description provided for @myStoreTagline.
  ///
  /// In en, this message translates to:
  /// **'Your books. Their next chapter.'**
  String get myStoreTagline;

  /// No description provided for @saleListingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} sale listings'**
  String saleListingCount(int count);

  /// No description provided for @addBook.
  ///
  /// In en, this message translates to:
  /// **'Add Book'**
  String get addBook;

  /// No description provided for @exchangeBook.
  ///
  /// In en, this message translates to:
  /// **'Exchange Book'**
  String get exchangeBook;

  /// No description provided for @storeAllTab.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get storeAllTab;

  /// No description provided for @salesBooksTab.
  ///
  /// In en, this message translates to:
  /// **'Sales Books'**
  String get salesBooksTab;

  /// No description provided for @booksForSale.
  ///
  /// In en, this message translates to:
  /// **'Books for sale'**
  String get booksForSale;

  /// No description provided for @reviewsAboutMe.
  ///
  /// In en, this message translates to:
  /// **'Reviews about me'**
  String get reviewsAboutMe;

  /// No description provided for @sellerReviewCount.
  ///
  /// In en, this message translates to:
  /// **'{count} reviews'**
  String sellerReviewCount(int count);

  /// No description provided for @noWrittenReviews.
  ///
  /// In en, this message translates to:
  /// **'No written reviews yet'**
  String get noWrittenReviews;

  /// No description provided for @inviteReaderReview.
  ///
  /// In en, this message translates to:
  /// **'After a purchase or exchange, invite your reader to share their experience.'**
  String get inviteReaderReview;

  /// No description provided for @storeAwningEyebrow.
  ///
  /// In en, this message translates to:
  /// **'PRE-LOVED BOOKS'**
  String get storeAwningEyebrow;

  /// No description provided for @storeListingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} listings'**
  String storeListingsCount(int count);

  /// No description provided for @storeReviewsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} reviews'**
  String storeReviewsCount(int count);

  /// No description provided for @yourListing.
  ///
  /// In en, this message translates to:
  /// **'Your listing'**
  String get yourListing;

  /// No description provided for @listingActive.
  ///
  /// In en, this message translates to:
  /// **'Active listing'**
  String get listingActive;

  /// No description provided for @listingReserved.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get listingReserved;

  /// No description provided for @listingSold.
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get listingSold;

  /// No description provided for @conditionNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get conditionNew;

  /// No description provided for @conditionLikeNew.
  ///
  /// In en, this message translates to:
  /// **'Like new'**
  String get conditionLikeNew;

  /// No description provided for @conditionGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get conditionGood;

  /// No description provided for @conditionFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get conditionFair;

  /// No description provided for @listingSaleCondition.
  ///
  /// In en, this message translates to:
  /// **'For sale · {condition}'**
  String listingSaleCondition(String condition);

  /// No description provided for @listingExchangeCondition.
  ///
  /// In en, this message translates to:
  /// **'For exchange · {condition}'**
  String listingExchangeCondition(String condition);

  /// No description provided for @listingPriceCondition.
  ///
  /// In en, this message translates to:
  /// **'{type} · {price}'**
  String listingPriceCondition(String type, String price);

  /// No description provided for @listingStatusCondition.
  ///
  /// In en, this message translates to:
  /// **'{condition} · {status}'**
  String listingStatusCondition(String condition, String status);

  /// No description provided for @listingFromSeller.
  ///
  /// In en, this message translates to:
  /// **'From {seller}'**
  String listingFromSeller(String seller);

  /// No description provided for @myStoreEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your shelves are ready'**
  String get myStoreEmptyTitle;

  /// No description provided for @myStoreEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'List a book for sale or publish an exchange proposal to get started.'**
  String get myStoreEmptySubtitle;

  /// No description provided for @addSaleListing.
  ///
  /// In en, this message translates to:
  /// **'Add a Book for Sale'**
  String get addSaleListing;

  /// No description provided for @addExchangeProposal.
  ///
  /// In en, this message translates to:
  /// **'Add an Exchange Proposal'**
  String get addExchangeProposal;

  /// No description provided for @browseStore.
  ///
  /// In en, this message translates to:
  /// **'Browse the Store'**
  String get browseStore;

  /// No description provided for @noSaleBooksTitle.
  ///
  /// In en, this message translates to:
  /// **'No books listed for sale'**
  String get noSaleBooksTitle;

  /// No description provided for @noSaleBooksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Make room for your next read. Publish your first sale listing when you\'re ready.'**
  String get noSaleBooksSubtitle;

  /// No description provided for @shopName.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s Bookshop'**
  String shopName(String name);

  /// No description provided for @featureComingLater.
  ///
  /// In en, this message translates to:
  /// **'This feature is coming in a future update.'**
  String get featureComingLater;

  /// No description provided for @listingVisibleToReaders.
  ///
  /// In en, this message translates to:
  /// **'Your listing is visible to readers.'**
  String get listingVisibleToReaders;

  /// No description provided for @listingInformation.
  ///
  /// In en, this message translates to:
  /// **'Listing information'**
  String get listingInformation;

  /// No description provided for @sellingPriceDA.
  ///
  /// In en, this message translates to:
  /// **'Selling price (DA)'**
  String get sellingPriceDA;

  /// No description provided for @exchangeNote.
  ///
  /// In en, this message translates to:
  /// **'Exchange note'**
  String get exchangeNote;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'Required field'**
  String get requiredField;

  /// No description provided for @descriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get descriptionLabel;

  /// No description provided for @conditionLabel.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get conditionLabel;

  /// No description provided for @saveListingChanges.
  ///
  /// In en, this message translates to:
  /// **'Save listing changes'**
  String get saveListingChanges;

  /// No description provided for @removeListing.
  ///
  /// In en, this message translates to:
  /// **'Remove listing'**
  String get removeListing;

  /// No description provided for @removeListingQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove listing?'**
  String get removeListingQuestion;

  /// No description provided for @removeListingWarning.
  ///
  /// In en, this message translates to:
  /// **'This removes your listing from the BookHive Store. Readers will no longer see it.'**
  String get removeListingWarning;

  /// No description provided for @couldNotSaveListing.
  ///
  /// In en, this message translates to:
  /// **'Could not save listing changes.'**
  String get couldNotSaveListing;

  /// No description provided for @couldNotRemoveListing.
  ///
  /// In en, this message translates to:
  /// **'Could not remove listing.'**
  String get couldNotRemoveListing;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count}m ago'**
  String minutesAgo(int count);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count}h ago'**
  String hoursAgo(int count);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count}d ago'**
  String daysAgo(int count);

  /// No description provided for @updatedJustNow.
  ///
  /// In en, this message translates to:
  /// **'Updated just now'**
  String get updatedJustNow;

  /// No description provided for @editedJustNow.
  ///
  /// In en, this message translates to:
  /// **'Edited just now'**
  String get editedJustNow;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @sortPrefix.
  ///
  /// In en, this message translates to:
  /// **'Sort: {sort}'**
  String sortPrefix(String sort);

  /// No description provided for @sortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get sortRecent;

  /// No description provided for @sortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get sortTitle;

  /// No description provided for @sortRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get sortRating;

  /// No description provided for @sortAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get sortAll;

  /// No description provided for @sortDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get sortDate;

  /// No description provided for @sortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sortName;

  /// No description provided for @sortRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get sortRate;

  /// No description provided for @sortPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get sortPrice;

  /// No description provided for @storeOwnerBooksForSale.
  ///
  /// In en, this message translates to:
  /// **'Store owner · Books for sale'**
  String get storeOwnerBooksForSale;

  /// No description provided for @contactSeller.
  ///
  /// In en, this message translates to:
  /// **'Contact seller'**
  String get contactSeller;

  /// No description provided for @buyBook.
  ///
  /// In en, this message translates to:
  /// **'Buy book'**
  String get buyBook;

  /// No description provided for @removeNotification.
  ///
  /// In en, this message translates to:
  /// **'Remove notification'**
  String get removeNotification;

  /// No description provided for @overviewTab.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overviewTab;

  /// No description provided for @readingTabCount.
  ///
  /// In en, this message translates to:
  /// **'Reading · {count}'**
  String readingTabCount(int count);

  /// No description provided for @finishedTabCount.
  ///
  /// In en, this message translates to:
  /// **'Finished · {count}'**
  String finishedTabCount(int count);

  /// No description provided for @wantTabCount.
  ///
  /// In en, this message translates to:
  /// **'Want · {count}'**
  String wantTabCount(int count);

  /// No description provided for @arrangeExchange.
  ///
  /// In en, this message translates to:
  /// **'Arrange book exchange'**
  String get arrangeExchange;

  /// No description provided for @contactOutsideApp.
  ///
  /// In en, this message translates to:
  /// **'Contact happens directly outside BookHive. Reach out to arrange pickup or delivery.'**
  String get contactOutsideApp;

  /// No description provided for @copyPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Copy phone number'**
  String get copyPhoneNumber;

  /// No description provided for @phoneCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied {phone}'**
  String phoneCopied(String phone);

  /// No description provided for @updatedToday.
  ///
  /// In en, this message translates to:
  /// **'Updated today'**
  String get updatedToday;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
