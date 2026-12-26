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

  /// No description provided for @searchIn.
  ///
  /// In en, this message translates to:
  /// **'Search in'**
  String get searchIn;

  /// No description provided for @isbnLabel.
  ///
  /// In en, this message translates to:
  /// **'ISBN'**
  String get isbnLabel;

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

  /// No description provided for @earlierLabel.
  ///
  /// In en, this message translates to:
  /// **'EARLIER'**
  String get earlierLabel;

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
  /// **'Give your books a little finish line.'**
  String get goalsFinishLine;

  /// No description provided for @goalsNoCurrentBooks.
  ///
  /// In en, this message translates to:
  /// **'No books here yet'**
  String get goalsNoCurrentBooks;

  /// No description provided for @goalsMarkReading.
  ///
  /// In en, this message translates to:
  /// **'Start reading a book, or add one you want to read, to give it a finish-by date.'**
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
  /// **'{count, plural, =1{1 more book} other{{count} more books}} by 31 Dec {year}'**
  String goalsYearRemaining(int count, int year);

  /// No description provided for @goalsMonthRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more book} other{{count} more books}} by {day} {month} {year}'**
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

  /// No description provided for @bookRatings.
  ///
  /// In en, this message translates to:
  /// **'Book ratings'**
  String get bookRatings;

  /// No description provided for @ratingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No ratings yet} =1{1 rating} other{{count} ratings}}'**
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
  String availableFromPrice(String price);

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

  /// No description provided for @postDeletedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Post deleted.'**
  String get postDeletedSuccess;

  /// No description provided for @myStoreTagline.
  ///
  /// In en, this message translates to:
  /// **'Your books. Their next chapter.'**
  String get myStoreTagline;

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
  /// **'{count, plural, =1{1 review} other{{count} reviews}}'**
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
  /// **'{count, plural, =1{1 listing} other{{count} listings}}'**
  String storeListingsCount(int count);

  /// No description provided for @storeReviewsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 review} other{{count} reviews}}'**
  String storeReviewsCount(int count);

  /// No description provided for @listingActive.
  ///
  /// In en, this message translates to:
  /// **'Active listing'**
  String get listingActive;

  /// No description provided for @listingReserved.
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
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

  /// No description provided for @contactSeller.
  ///
  /// In en, this message translates to:
  /// **'Contact seller'**
  String get contactSeller;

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

  /// No description provided for @aboutThisCopy.
  ///
  /// In en, this message translates to:
  /// **'About this copy'**
  String get aboutThisCopy;

  /// No description provided for @acceptSwap.
  ///
  /// In en, this message translates to:
  /// **'Accept exchange'**
  String get acceptSwap;

  /// No description provided for @acceptSwapHelp.
  ///
  /// In en, this message translates to:
  /// **'Both listed copies will be reserved, and you will each see the other\'s phone number.'**
  String get acceptSwapHelp;

  /// No description provided for @acceptSwapQuestion.
  ///
  /// In en, this message translates to:
  /// **'Accept this exchange?'**
  String get acceptSwapQuestion;

  /// No description provided for @addAnotherExchange.
  ///
  /// In en, this message translates to:
  /// **'Add another exchange proposal'**
  String get addAnotherExchange;

  /// No description provided for @addBookTo.
  ///
  /// In en, this message translates to:
  /// **'Add a book to {shelf}'**
  String addBookTo(String shelf);

  /// No description provided for @addCover.
  ///
  /// In en, this message translates to:
  /// **'Add cover'**
  String get addCover;

  /// No description provided for @addExchangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Add an exchange proposal'**
  String get addExchangeTitle;

  /// No description provided for @addListingHelp.
  ///
  /// In en, this message translates to:
  /// **'Fields marked with * are required.'**
  String get addListingHelp;

  /// No description provided for @addNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get addNoteTitle;

  /// No description provided for @addPicture.
  ///
  /// In en, this message translates to:
  /// **'Add a picture'**
  String get addPicture;

  /// No description provided for @addSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a book for sale'**
  String get addSaleTitle;

  /// No description provided for @addToCatalogue.
  ///
  /// In en, this message translates to:
  /// **'Add to the catalogue'**
  String get addToCatalogue;

  /// No description provided for @addedToShelf.
  ///
  /// In en, this message translates to:
  /// **'Saved to {shelf}.'**
  String addedToShelf(String shelf);

  /// No description provided for @alertBookCommented.
  ///
  /// In en, this message translates to:
  /// **'*{name}* also reviewed *{book}*.'**
  String alertBookCommented(String name, String book);

  /// No description provided for @alertDeadline.
  ///
  /// In en, this message translates to:
  /// **'You planned to finish *{book}* by *{date}*.'**
  String alertDeadline(String book, String date);

  /// No description provided for @alertExchangeAccepted.
  ///
  /// In en, this message translates to:
  /// **'*{name}* accepted your exchange offer for *{wanted}* and *{offered}*.'**
  String alertExchangeAccepted(String name, String wanted, String offered);

  /// No description provided for @alertExchangeDeclined.
  ///
  /// In en, this message translates to:
  /// **'*{name}* declined your exchange offer for *{wanted}* and *{offered}*.'**
  String alertExchangeDeclined(String name, String wanted, String offered);

  /// No description provided for @alertExchangeProposal.
  ///
  /// In en, this message translates to:
  /// **'*{name}* proposed an exchange for *{wanted}*, offering *{offered}*.'**
  String alertExchangeProposal(String name, String offered, String wanted);

  /// No description provided for @alertListingSaved.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{Your listing *{book}* was saved by 1 reader.} other{Your listing *{book}* was saved by {n} readers.}}'**
  String alertListingSaved(int n, String book);

  /// No description provided for @alertPackageActive.
  ///
  /// In en, this message translates to:
  /// **'Your BookHive package is now active. Enjoy!'**
  String get alertPackageActive;

  /// No description provided for @alertPostCommented.
  ///
  /// In en, this message translates to:
  /// **'*{name}* commented on your post.'**
  String alertPostCommented(String name);

  /// No description provided for @alertPostLiked.
  ///
  /// In en, this message translates to:
  /// **'*{name}* liked your post.'**
  String alertPostLiked(String name);

  /// No description provided for @alertReminder.
  ///
  /// In en, this message translates to:
  /// **'Your story is waiting. Time to pick up *{book}* again.'**
  String alertReminder(String book);

  /// No description provided for @alertReviewLiked.
  ///
  /// In en, this message translates to:
  /// **'*{name}* liked your review of *{book}*.'**
  String alertReviewLiked(String name, String book);

  /// No description provided for @alertSellerReviewed.
  ///
  /// In en, this message translates to:
  /// **'*{name}* left a review on your shop.'**
  String alertSellerReviewed(String name);

  /// No description provided for @alertWishlist.
  ///
  /// In en, this message translates to:
  /// **'*{name}* is selling a book you want: *{book}*.'**
  String alertWishlist(String name, String book);

  /// No description provided for @allBooks.
  ///
  /// In en, this message translates to:
  /// **'All books'**
  String get allBooks;

  /// No description provided for @alreadyInHive.
  ///
  /// In en, this message translates to:
  /// **'Already in the hive?'**
  String get alreadyInHive;

  /// No description provided for @andWord.
  ///
  /// In en, this message translates to:
  /// **'and'**
  String get andWord;

  /// No description provided for @anyLabel.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get anyLabel;

  /// No description provided for @arrangeHandover.
  ///
  /// In en, this message translates to:
  /// **'Agree on the handover together'**
  String get arrangeHandover;

  /// No description provided for @authorLabel.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get authorLabel;

  /// No description provided for @awaitingReply.
  ///
  /// In en, this message translates to:
  /// **'Awaiting {name}\'s reply'**
  String awaitingReply(String name);

  /// No description provided for @backToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to login'**
  String get backToLogin;

  /// No description provided for @badgeForSale.
  ///
  /// In en, this message translates to:
  /// **'For sale'**
  String get badgeForSale;

  /// No description provided for @badgeMostLoved.
  ///
  /// In en, this message translates to:
  /// **'Most loved'**
  String get badgeMostLoved;

  /// No description provided for @bioHint.
  ///
  /// In en, this message translates to:
  /// **'What do you love to read?'**
  String get bioHint;

  /// No description provided for @blurSelectedText.
  ///
  /// In en, this message translates to:
  /// **'Blur selected text'**
  String get blurSelectedText;

  /// No description provided for @bookAbandoned.
  ///
  /// In en, this message translates to:
  /// **'Abandoned'**
  String get bookAbandoned;

  /// No description provided for @bookCopied.
  ///
  /// In en, this message translates to:
  /// **'Book details copied. Paste them anywhere to share.'**
  String get bookCopied;

  /// No description provided for @bookCoverHelp.
  ///
  /// In en, this message translates to:
  /// **'Add a clear photo of the front cover.'**
  String get bookCoverHelp;

  /// No description provided for @bookCoverLabel.
  ///
  /// In en, this message translates to:
  /// **'Book cover'**
  String get bookCoverLabel;

  /// No description provided for @bookFinishedMessage.
  ///
  /// In en, this message translates to:
  /// **'Well done! The book is on your finished shelf.'**
  String get bookFinishedMessage;

  /// No description provided for @bookForBook.
  ///
  /// In en, this message translates to:
  /// **'Book for book. No payment needed.'**
  String get bookForBook;

  /// No description provided for @bookForSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Book for sale'**
  String get bookForSaleTitle;

  /// No description provided for @bookLanguageArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get bookLanguageArabic;

  /// No description provided for @bookLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get bookLanguageEnglish;

  /// No description provided for @bookLanguageFrench.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get bookLanguageFrench;

  /// No description provided for @bookLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'Book language'**
  String get bookLanguageLabel;

  /// No description provided for @bookPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get bookPaused;

  /// No description provided for @bookRemoved.
  ///
  /// In en, this message translates to:
  /// **'Book removed from your library.'**
  String get bookRemoved;

  /// No description provided for @bookStaysYours.
  ///
  /// In en, this message translates to:
  /// **'Your book stays yours until you both agree.'**
  String get bookStaysYours;

  /// No description provided for @bookTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Book title'**
  String get bookTitleLabel;

  /// No description provided for @booksCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 book} other{{n} books}}'**
  String booksCount(int n);

  /// No description provided for @booksForExchange.
  ///
  /// In en, this message translates to:
  /// **'Books for exchange'**
  String get booksForExchange;

  /// No description provided for @booksFrom.
  ///
  /// In en, this message translates to:
  /// **'Books from {name}'**
  String booksFrom(String name);

  /// No description provided for @booksThisYear.
  ///
  /// In en, this message translates to:
  /// **'books this year'**
  String get booksThisYear;

  /// No description provided for @cancelOrder.
  ///
  /// In en, this message translates to:
  /// **'Cancel this order'**
  String get cancelOrder;

  /// No description provided for @changeCover.
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get changeCover;

  /// No description provided for @changeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email address'**
  String get changeEmail;

  /// No description provided for @changePicture.
  ///
  /// In en, this message translates to:
  /// **'Change picture'**
  String get changePicture;

  /// No description provided for @checkHighlightedFields.
  ///
  /// In en, this message translates to:
  /// **'Check the highlighted fields.'**
  String get checkHighlightedFields;

  /// No description provided for @checkPageNumbers.
  ///
  /// In en, this message translates to:
  /// **'The current page must be between 0 and the last page.'**
  String get checkPageNumbers;

  /// No description provided for @checkSpam.
  ///
  /// In en, this message translates to:
  /// **'Not there? Check your spam folder.'**
  String get checkSpam;

  /// No description provided for @chooseAnotherBook.
  ///
  /// In en, this message translates to:
  /// **'Choose another book'**
  String get chooseAnotherBook;

  /// No description provided for @chooseBook.
  ///
  /// In en, this message translates to:
  /// **'Choose a book'**
  String get chooseBook;

  /// No description provided for @chooseBookToOffer.
  ///
  /// In en, this message translates to:
  /// **'Choose a book to offer'**
  String get chooseBookToOffer;

  /// No description provided for @chooseDuration.
  ///
  /// In en, this message translates to:
  /// **'Choose your duration'**
  String get chooseDuration;

  /// No description provided for @choosePackage.
  ///
  /// In en, this message translates to:
  /// **'Choose your package'**
  String get choosePackage;

  /// No description provided for @chooseStarsFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a star rating first.'**
  String get chooseStarsFirst;

  /// No description provided for @cityHint.
  ///
  /// In en, this message translates to:
  /// **'Algiers'**
  String get cityHint;

  /// No description provided for @cityLabel.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get cityLabel;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @clearText.
  ///
  /// In en, this message translates to:
  /// **'Clear text'**
  String get clearText;

  /// No description provided for @commentsCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Comments} =1{1 comment} other{{n} comments}}'**
  String commentsCount(int n);

  /// No description provided for @confirmPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Repeat your password'**
  String get confirmPasswordHint;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPasswordLabel;

  /// No description provided for @confirmationMaybeDone.
  ///
  /// In en, this message translates to:
  /// **'Your email may already be confirmed. Try logging in.'**
  String get confirmationMaybeDone;

  /// No description provided for @contactEyebrow.
  ///
  /// In en, this message translates to:
  /// **'CONTACT'**
  String get contactEyebrow;

  /// No description provided for @contactPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Contact phone'**
  String get contactPhoneLabel;

  /// No description provided for @contactThemAt.
  ///
  /// In en, this message translates to:
  /// **'You can contact them at {phone}'**
  String contactThemAt(String phone);

  /// No description provided for @continueFree.
  ///
  /// In en, this message translates to:
  /// **'Continue with the free version'**
  String get continueFree;

  /// No description provided for @continueToLogin.
  ///
  /// In en, this message translates to:
  /// **'Go to login'**
  String get continueToLogin;

  /// No description provided for @couldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load this page'**
  String get couldNotLoad;

  /// No description provided for @couldNotOpenPhotos.
  ///
  /// In en, this message translates to:
  /// **'Could not open your photos. Check the app permissions.'**
  String get couldNotOpenPhotos;

  /// No description provided for @createFirstPost.
  ///
  /// In en, this message translates to:
  /// **'Write your first post'**
  String get createFirstPost;

  /// No description provided for @createPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Create a password'**
  String get createPasswordHint;

  /// No description provided for @daysLeft.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day left} other{{n} days left}}'**
  String daysLeft(int n);

  /// No description provided for @daysLeftPace.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day left} other{{n} days left}} · {pages, plural, =1{1 page a day} other{{pages} pages a day}}'**
  String daysLeftPace(int n, int pages);

  /// No description provided for @daysOverdue.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day overdue} other{{n} days overdue}}'**
  String daysOverdue(int n);

  /// No description provided for @declineSwap.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get declineSwap;

  /// No description provided for @declineSwapHelp.
  ///
  /// In en, this message translates to:
  /// **'The reader will be told that you declined.'**
  String get declineSwapHelp;

  /// No description provided for @declineSwapQuestion.
  ///
  /// In en, this message translates to:
  /// **'Decline this exchange?'**
  String get declineSwapQuestion;

  /// No description provided for @deleteGoal.
  ///
  /// In en, this message translates to:
  /// **'Delete goal'**
  String get deleteGoal;

  /// No description provided for @deleteGoalQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete goal?'**
  String get deleteGoalQuestion;

  /// No description provided for @deleteGoalWarning.
  ///
  /// In en, this message translates to:
  /// **'This takes the book out of this section and deletes its finish-by date. The book and your progress stay in My Library.'**
  String get deleteGoalWarning;

  /// No description provided for @deleteNote.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get deleteNote;

  /// No description provided for @deleteNoteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete note?'**
  String get deleteNoteQuestion;

  /// No description provided for @deleteNoteWarning.
  ///
  /// In en, this message translates to:
  /// **'This removes the note from your reading journal. Your book and any shared posts stay unchanged.'**
  String get deleteNoteWarning;

  /// No description provided for @didNotGetEmail.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get the email?'**
  String get didNotGetEmail;

  /// No description provided for @doneLabel.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneLabel;

  /// No description provided for @dueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get dueToday;

  /// No description provided for @durationHelp.
  ///
  /// In en, this message translates to:
  /// **'You pay once for the full period. The monthly price is shown for comparison.'**
  String get durationHelp;

  /// No description provided for @durationMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get durationMonthly;

  /// No description provided for @durationMonths.
  ///
  /// In en, this message translates to:
  /// **'{n} months'**
  String durationMonths(int n);

  /// No description provided for @durationYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get durationYearly;

  /// No description provided for @editGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Goal'**
  String get editGoalTitle;

  /// No description provided for @editLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editLabel;

  /// No description provided for @editList.
  ///
  /// In en, this message translates to:
  /// **'Edit list'**
  String get editList;

  /// No description provided for @editNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Note'**
  String get editNoteTitle;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @emailResent.
  ///
  /// In en, this message translates to:
  /// **'We sent the email again.'**
  String get emailResent;

  /// No description provided for @emailSentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox. The link is on its way.'**
  String get emailSentSubtitle;

  /// No description provided for @emailSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Email sent!'**
  String get emailSentTitle;

  /// No description provided for @emptyShelfTitle.
  ///
  /// In en, this message translates to:
  /// **'This shelf is empty'**
  String get emptyShelfTitle;

  /// No description provided for @enterPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get enterPasswordHint;

  /// No description provided for @enterValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get enterValidEmail;

  /// No description provided for @enterValidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get enterValidNumber;

  /// No description provided for @enterValidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number.'**
  String get enterValidPhone;

  /// No description provided for @enterValidPrice.
  ///
  /// In en, this message translates to:
  /// **'Enter a price above 0.'**
  String get enterValidPrice;

  /// No description provided for @enterYourName.
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get enterYourName;

  /// No description provided for @exchangeAcceptedStatus.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get exchangeAcceptedStatus;

  /// No description provided for @exchangeBooksTab.
  ///
  /// In en, this message translates to:
  /// **'Exchange Books'**
  String get exchangeBooksTab;

  /// No description provided for @exchangeDeclinedStatus.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get exchangeDeclinedStatus;

  /// No description provided for @exchangeDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Exchange details'**
  String get exchangeDetailsTitle;

  /// No description provided for @exchangeIsLive.
  ///
  /// In en, this message translates to:
  /// **'Your exchange listing is live'**
  String get exchangeIsLive;

  /// No description provided for @exchangeListingTitle.
  ///
  /// In en, this message translates to:
  /// **'Exchange listing'**
  String get exchangeListingTitle;

  /// No description provided for @exchangeMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Would you be interested in this book? I think you might love it!'**
  String get exchangeMessageHint;

  /// No description provided for @exchangePending.
  ///
  /// In en, this message translates to:
  /// **'Awaiting reply'**
  String get exchangePending;

  /// No description provided for @exchangeProposalTitle.
  ///
  /// In en, this message translates to:
  /// **'Exchange proposal'**
  String get exchangeProposalTitle;

  /// No description provided for @exchangeProposalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Exchange proposals'**
  String get exchangeProposalsTitle;

  /// No description provided for @exchangeWishHint.
  ///
  /// In en, this message translates to:
  /// **'Looking for fantasy or magical realism'**
  String get exchangeWishHint;

  /// No description provided for @exchangeWishLabel.
  ///
  /// In en, this message translates to:
  /// **'What would you like in return?'**
  String get exchangeWishLabel;

  /// No description provided for @exchangeWithdrawnStatus.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get exchangeWithdrawnStatus;

  /// No description provided for @exportNotes.
  ///
  /// In en, this message translates to:
  /// **'Copy all notes'**
  String get exportNotes;

  /// No description provided for @extendPackage.
  ///
  /// In en, this message translates to:
  /// **'Order more time'**
  String get extendPackage;

  /// No description provided for @favoriteGenresLabel.
  ///
  /// In en, this message translates to:
  /// **'Favorite genres'**
  String get favoriteGenresLabel;

  /// No description provided for @filterAuthorHint.
  ///
  /// In en, this message translates to:
  /// **'Any author'**
  String get filterAuthorHint;

  /// No description provided for @finishBookHelp.
  ///
  /// In en, this message translates to:
  /// **'How was it? Your rating and thoughts help other readers. You can also skip this.'**
  String get finishBookHelp;

  /// No description provided for @finishBookTitle.
  ///
  /// In en, this message translates to:
  /// **'You finished it!'**
  String get finishBookTitle;

  /// No description provided for @finishBy.
  ///
  /// In en, this message translates to:
  /// **'Finish by'**
  String get finishBy;

  /// No description provided for @finishedEyebrow.
  ///
  /// In en, this message translates to:
  /// **'STORIES YOU LOVED'**
  String get finishedEyebrow;

  /// No description provided for @finishingConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Finishing your confirmation...'**
  String get finishingConfirmation;

  /// No description provided for @finishingGoalOf.
  ///
  /// In en, this message translates to:
  /// **'{book} · Finishing goal'**
  String finishingGoalOf(String book);

  /// No description provided for @followOfferInStore.
  ///
  /// In en, this message translates to:
  /// **'You can follow your offer in My Store.'**
  String get followOfferInStore;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @forgotPasswordHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter the email you used to join. We\'ll send you a link to choose a new password.'**
  String get forgotPasswordHelp;

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let\'s get you back to your hive.'**
  String get forgotPasswordSubtitle;

  /// No description provided for @formatHardcover.
  ///
  /// In en, this message translates to:
  /// **'Hardcover'**
  String get formatHardcover;

  /// No description provided for @formatLabel.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get formatLabel;

  /// No description provided for @formatPaperback.
  ///
  /// In en, this message translates to:
  /// **'Paperback'**
  String get formatPaperback;

  /// No description provided for @fullNameHint.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get fullNameHint;

  /// No description provided for @generalNote.
  ///
  /// In en, this message translates to:
  /// **'General note'**
  String get generalNote;

  /// No description provided for @goToMyStore.
  ///
  /// In en, this message translates to:
  /// **'Go to My Store'**
  String get goToMyStore;

  /// No description provided for @goalDateSaved.
  ///
  /// In en, this message translates to:
  /// **'Finish-by date set to {date}.'**
  String goalDateSaved(String date);

  /// No description provided for @goalDeleted.
  ///
  /// In en, this message translates to:
  /// **'Finishing goal removed for {book}.'**
  String goalDeleted(String book);

  /// No description provided for @goalMonthProgress.
  ///
  /// In en, this message translates to:
  /// **'This month: {done} / {target}'**
  String goalMonthProgress(int done, int target);

  /// No description provided for @goodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon, {name}'**
  String goodAfternoon(String name);

  /// No description provided for @goodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening, {name}'**
  String goodEvening(String name);

  /// No description provided for @handoverHint.
  ///
  /// In en, this message translates to:
  /// **'Meet in person or by post'**
  String get handoverHint;

  /// No description provided for @handoverLabel.
  ///
  /// In en, this message translates to:
  /// **'Handover preference'**
  String get handoverLabel;

  /// No description provided for @homeNoBooks.
  ///
  /// In en, this message translates to:
  /// **'There are no books in this category yet.'**
  String get homeNoBooks;

  /// No description provided for @homeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search books, authors...'**
  String get homeSearchHint;

  /// No description provided for @keepBrowsing.
  ///
  /// In en, this message translates to:
  /// **'Keep browsing'**
  String get keepBrowsing;

  /// No description provided for @lastRead.
  ///
  /// In en, this message translates to:
  /// **'Last read: {when}'**
  String lastRead(String when);

  /// No description provided for @lastUpdate.
  ///
  /// In en, this message translates to:
  /// **'Updated: {when}'**
  String lastUpdate(String when);

  /// No description provided for @leaveReview.
  ///
  /// In en, this message translates to:
  /// **'Leave a review'**
  String get leaveReview;

  /// No description provided for @legalNotice.
  ///
  /// In en, this message translates to:
  /// **'By joining, you accept the'**
  String get legalNotice;

  /// No description provided for @libraryCounts.
  ///
  /// In en, this message translates to:
  /// **'{reading} reading · {saved} saved'**
  String libraryCounts(int reading, int saved);

  /// No description provided for @listedByReader.
  ///
  /// In en, this message translates to:
  /// **'Listed by a BookHive reader'**
  String get listedByReader;

  /// No description provided for @listingDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'A warm, funny romance. Clean pages, light wear on the corners.'**
  String get listingDescriptionHint;

  /// No description provided for @listingHiddenFromStore.
  ///
  /// In en, this message translates to:
  /// **'This listing is not shown to readers in the store.'**
  String get listingHiddenFromStore;

  /// No description provided for @listingPublished.
  ///
  /// In en, this message translates to:
  /// **'Your listing is live.'**
  String get listingPublished;

  /// No description provided for @listingRemoved.
  ///
  /// In en, this message translates to:
  /// **'Listing removed.'**
  String get listingRemoved;

  /// No description provided for @listingSaved.
  ///
  /// In en, this message translates to:
  /// **'Listing saved.'**
  String get listingSaved;

  /// No description provided for @listingSavedChanges.
  ///
  /// In en, this message translates to:
  /// **'Listing updated.'**
  String get listingSavedChanges;

  /// No description provided for @makePrivate.
  ///
  /// In en, this message translates to:
  /// **'Make private'**
  String get makePrivate;

  /// No description provided for @markAsFinished.
  ///
  /// In en, this message translates to:
  /// **'Mark as finished'**
  String get markAsFinished;

  /// No description provided for @memberSince.
  ///
  /// In en, this message translates to:
  /// **'Member since {year}'**
  String memberSince(String year);

  /// No description provided for @messageTo.
  ///
  /// In en, this message translates to:
  /// **'Message to {name}'**
  String messageTo(String name);

  /// No description provided for @myStoreEmptyTagline.
  ///
  /// In en, this message translates to:
  /// **'Your little shop is ready when you are.'**
  String get myStoreEmptyTagline;

  /// No description provided for @myStoreTitle.
  ///
  /// In en, this message translates to:
  /// **'My Store'**
  String get myStoreTitle;

  /// No description provided for @newBookDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'What is this book about?'**
  String get newBookDescriptionHint;

  /// No description provided for @newBookTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a new book'**
  String get newBookTitle;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// No description provided for @newPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password for your account.'**
  String get newPasswordSubtitle;

  /// No description provided for @newPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'A fresh start.'**
  String get newPasswordTitle;

  /// No description provided for @newToBookHive.
  ///
  /// In en, this message translates to:
  /// **'New to BookHive?'**
  String get newToBookHive;

  /// No description provided for @nextChapterStarts.
  ///
  /// In en, this message translates to:
  /// **'Your book\'s next chapter starts here.'**
  String get nextChapterStarts;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// No description provided for @noActiveListingsOf.
  ///
  /// In en, this message translates to:
  /// **'{username} has no active listings right now.'**
  String noActiveListingsOf(String username);

  /// No description provided for @noAvailableBooks.
  ///
  /// In en, this message translates to:
  /// **'No available books'**
  String get noAvailableBooks;

  /// No description provided for @noBookToOffer.
  ///
  /// In en, this message translates to:
  /// **'You have not chosen a book to offer yet'**
  String get noBookToOffer;

  /// No description provided for @noCommentsYet.
  ///
  /// In en, this message translates to:
  /// **'No comments yet. Start the conversation.'**
  String get noCommentsYet;

  /// No description provided for @noEmailApp.
  ///
  /// In en, this message translates to:
  /// **'No email app was found on this device.'**
  String get noEmailApp;

  /// No description provided for @noExchangeBooksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Put a book you\'ve finished into another reader\'s hands, and discover a story that\'s new to you.'**
  String get noExchangeBooksSubtitle;

  /// No description provided for @noExchangeBooksTitle.
  ///
  /// In en, this message translates to:
  /// **'No books available for exchange'**
  String get noExchangeBooksTitle;

  /// No description provided for @noFinishedFound.
  ///
  /// In en, this message translates to:
  /// **'No finished books found'**
  String get noFinishedFound;

  /// No description provided for @noFinishedYet.
  ///
  /// In en, this message translates to:
  /// **'Books you finish will be kept here.'**
  String get noFinishedYet;

  /// No description provided for @noNotesForBook.
  ///
  /// In en, this message translates to:
  /// **'No notes yet. Keep a thought, a quote or a question.'**
  String get noNotesForBook;

  /// No description provided for @noNotesFound.
  ///
  /// In en, this message translates to:
  /// **'No note matches your search.'**
  String get noNotesFound;

  /// No description provided for @noNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes here'**
  String get noNotesTitle;

  /// No description provided for @noNotesYet.
  ///
  /// In en, this message translates to:
  /// **'Open a book in My Library to write your first note.'**
  String get noNotesYet;

  /// No description provided for @noNotificationsHelp.
  ///
  /// In en, this message translates to:
  /// **'Likes, comments, exchange offers and reading reminders will show up here.'**
  String get noNotificationsHelp;

  /// No description provided for @noPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'No phone number provided'**
  String get noPhoneNumber;

  /// No description provided for @noPhoneShared.
  ///
  /// In en, this message translates to:
  /// **'{name} has not added a phone number yet.'**
  String noPhoneShared(String name);

  /// No description provided for @noProposalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Publish an exchange listing so readers can offer you a book from their shelves.'**
  String get noProposalsSubtitle;

  /// No description provided for @noProposalsTitle.
  ///
  /// In en, this message translates to:
  /// **'No exchange proposals yet'**
  String get noProposalsTitle;

  /// No description provided for @noReadersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try another name or username. Your next reading friend could be a different spelling away.'**
  String get noReadersSubtitle;

  /// No description provided for @noReadersTitle.
  ///
  /// In en, this message translates to:
  /// **'No readers just yet'**
  String get noReadersTitle;

  /// No description provided for @noSavedYet.
  ///
  /// In en, this message translates to:
  /// **'Save books you want to read and they will wait here.'**
  String get noSavedYet;

  /// No description provided for @noShelfResults.
  ///
  /// In en, this message translates to:
  /// **'Try another title or author.'**
  String get noShelfResults;

  /// No description provided for @noStoreResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches right now. Try other filters or come back soon.'**
  String get noStoreResults;

  /// No description provided for @notInLibraryHelp.
  ///
  /// In en, this message translates to:
  /// **'Add it to a shelf from its details page to follow your progress.'**
  String get notInLibraryHelp;

  /// No description provided for @notInLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'This book is not in your library'**
  String get notInLibraryTitle;

  /// No description provided for @noteDeleted.
  ///
  /// In en, this message translates to:
  /// **'Note deleted.'**
  String get noteDeleted;

  /// No description provided for @noteFrom.
  ///
  /// In en, this message translates to:
  /// **'A note from {name}'**
  String noteFrom(String name);

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Write what you are thinking...'**
  String get noteHint;

  /// No description provided for @noteIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write something first.'**
  String get noteIsEmpty;

  /// No description provided for @noteOptions.
  ///
  /// In en, this message translates to:
  /// **'Note options'**
  String get noteOptions;

  /// No description provided for @notePrivateAgain.
  ///
  /// In en, this message translates to:
  /// **'Only you can see this note now.'**
  String get notePrivateAgain;

  /// No description provided for @noteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved.'**
  String get noteSaved;

  /// No description provided for @noteShared.
  ///
  /// In en, this message translates to:
  /// **'Readers can now see this note on the book\'s page.'**
  String get noteShared;

  /// No description provided for @noteUpdated.
  ///
  /// In en, this message translates to:
  /// **'Note updated.'**
  String get noteUpdated;

  /// No description provided for @notesCopied.
  ///
  /// In en, this message translates to:
  /// **'Notes copied. Paste them anywhere.'**
  String get notesCopied;

  /// No description provided for @notesCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No notes} =1{1 note} other{{n} notes}}'**
  String notesCount(int n);

  /// No description provided for @offerAnotherBook.
  ///
  /// In en, this message translates to:
  /// **'Offer another book'**
  String get offerAnotherBook;

  /// No description provided for @offerNotFinal.
  ///
  /// In en, this message translates to:
  /// **'Sending an offer doesn\'t complete the exchange. {name} can accept or decline first.'**
  String offerNotFinal(String name);

  /// No description provided for @offerOnItsWay.
  ///
  /// In en, this message translates to:
  /// **'Your offer is on its way'**
  String get offerOnItsWay;

  /// No description provided for @offerOnItsWayHelp.
  ///
  /// In en, this message translates to:
  /// **'{name} will review {offered} in exchange for {wanted}. You\'ll get a notification when they reply.'**
  String offerOnItsWayHelp(String name, String offered, String wanted);

  /// No description provided for @offerWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Offer withdrawn.'**
  String get offerWithdrawn;

  /// No description provided for @offersFromReaders.
  ///
  /// In en, this message translates to:
  /// **'Offers from other readers'**
  String get offersFromReaders;

  /// No description provided for @openEmailApp.
  ///
  /// In en, this message translates to:
  /// **'Open email app'**
  String get openEmailApp;

  /// No description provided for @openLibraryFailed.
  ///
  /// In en, this message translates to:
  /// **'Open Library could not be reached. Try again, or type the details yourself.'**
  String get openLibraryFailed;

  /// No description provided for @openLibraryNothing.
  ///
  /// In en, this message translates to:
  /// **'Open Library has no match. You can type the details yourself.'**
  String get openLibraryNothing;

  /// No description provided for @openLibraryResults.
  ///
  /// In en, this message translates to:
  /// **'From Open Library'**
  String get openLibraryResults;

  /// No description provided for @openToSwap.
  ///
  /// In en, this message translates to:
  /// **'Open to a book swap'**
  String get openToSwap;

  /// No description provided for @orderCancelled.
  ///
  /// In en, this message translates to:
  /// **'Order cancelled.'**
  String get orderCancelled;

  /// No description provided for @orderPackage.
  ///
  /// In en, this message translates to:
  /// **'Order this package'**
  String get orderPackage;

  /// No description provided for @orderPendingHelp.
  ///
  /// In en, this message translates to:
  /// **'Your order is waiting for payment. The BookHive team activates the package once the payment is received.'**
  String get orderPendingHelp;

  /// No description provided for @orderSent.
  ///
  /// In en, this message translates to:
  /// **'Order received. The package starts once your payment is confirmed.'**
  String get orderSent;

  /// No description provided for @outgoingProposals.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No offers waiting for a reply} =1{1 outgoing proposal} other{{n} outgoing proposals}}'**
  String outgoingProposals(int n);

  /// No description provided for @ownedBy.
  ///
  /// In en, this message translates to:
  /// **'Owned by {name}'**
  String ownedBy(String name);

  /// No description provided for @packageActiveUntil.
  ///
  /// In en, this message translates to:
  /// **'Active until {date}'**
  String packageActiveUntil(String date);

  /// No description provided for @packageAdvertising.
  ///
  /// In en, this message translates to:
  /// **'Advertising'**
  String get packageAdvertising;

  /// No description provided for @packageAdvertisingDetails.
  ///
  /// In en, this message translates to:
  /// **'Up to 3 live ads at a time, for your listings or your store. It does not include the Premium benefits: you still see ads.'**
  String get packageAdvertisingDetails;

  /// No description provided for @packageAdvertisingTagline.
  ///
  /// In en, this message translates to:
  /// **'Create your own ads and show them across BookHive.'**
  String get packageAdvertisingTagline;

  /// No description provided for @packageBasic.
  ///
  /// In en, this message translates to:
  /// **'Premium Basic'**
  String get packageBasic;

  /// No description provided for @packageBasicTagline.
  ///
  /// In en, this message translates to:
  /// **'Ad-free browsing.'**
  String get packageBasicTagline;

  /// No description provided for @packagePending.
  ///
  /// In en, this message translates to:
  /// **'Order waiting for payment'**
  String get packagePending;

  /// No description provided for @packagePlus.
  ///
  /// In en, this message translates to:
  /// **'Premium Plus'**
  String get packagePlus;

  /// No description provided for @packagePlusDetails.
  ///
  /// In en, this message translates to:
  /// **'The books you sell come first on Home, in search results and in the store, with a Featured label.'**
  String get packagePlusDetails;

  /// No description provided for @packagePlusTagline.
  ///
  /// In en, this message translates to:
  /// **'Ad-free browsing + selling visibility.'**
  String get packagePlusTagline;

  /// No description provided for @packagesSettings.
  ///
  /// In en, this message translates to:
  /// **'Packages'**
  String get packagesSettings;

  /// No description provided for @packagesSettingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Premium and advertising'**
  String get packagesSettingsHelp;

  /// No description provided for @packagesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick one of our three packages, or keep reading for free.'**
  String get packagesSubtitle;

  /// No description provided for @packagesTitle.
  ///
  /// In en, this message translates to:
  /// **'A sweeter chapter starts here.'**
  String get packagesTitle;

  /// No description provided for @packagesWelcome.
  ///
  /// In en, this message translates to:
  /// **'YOU\'RE IN. WELCOME TO THE HIVE.'**
  String get packagesWelcome;

  /// No description provided for @pageCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 page} other{{n} pages}}'**
  String pageCount(int n);

  /// No description provided for @pageCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Number of pages'**
  String get pageCountLabel;

  /// No description provided for @pageLabel.
  ///
  /// In en, this message translates to:
  /// **'Page {n}'**
  String pageLabel(int n);

  /// No description provided for @pageProgress.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total} · {percent}%'**
  String pageProgress(int page, int total, int percent);

  /// No description provided for @pageShort.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get pageShort;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed. You are logged in.'**
  String get passwordChanged;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordRule.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters, with a number.'**
  String get passwordRule;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'The passwords do not match.'**
  String get passwordsDoNotMatch;

  /// No description provided for @paymentHelp.
  ///
  /// In en, this message translates to:
  /// **'Order here, then arrange the payment with the BookHive team. Nothing is charged in the app.'**
  String get paymentHelp;

  /// No description provided for @percentOff.
  ///
  /// In en, this message translates to:
  /// **'{n}% off'**
  String percentOff(int n);

  /// No description provided for @percentReadNoDeadline.
  ///
  /// In en, this message translates to:
  /// **'{n}% read · No deadline yet'**
  String percentReadNoDeadline(int n);

  /// No description provided for @personalNotesCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Personal notes} =1{1 personal note} other{{n} personal notes}}'**
  String personalNotesCount(int n);

  /// No description provided for @phoneOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number (optional)'**
  String get phoneOptionalLabel;

  /// No description provided for @phoneSharedAfterSwap.
  ///
  /// In en, this message translates to:
  /// **'Shown only to a reader whose exchange you accept.'**
  String get phoneSharedAfterSwap;

  /// No description provided for @phoneShownToBuyers.
  ///
  /// In en, this message translates to:
  /// **'Readers use it to contact you about this book.'**
  String get phoneShownToBuyers;

  /// No description provided for @photoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This photo is too large. Choose one under 10 MB.'**
  String get photoTooLarge;

  /// No description provided for @pickFromCatalogue.
  ///
  /// In en, this message translates to:
  /// **'Choose from the catalogue'**
  String get pickFromCatalogue;

  /// No description provided for @pickerNothingInCatalogue.
  ///
  /// In en, this message translates to:
  /// **'Not in the BookHive catalogue yet.'**
  String get pickerNothingInCatalogue;

  /// No description provided for @postNotFound.
  ///
  /// In en, this message translates to:
  /// **'Post not found'**
  String get postNotFound;

  /// No description provided for @postNotFoundHelp.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted by its author.'**
  String get postNotFoundHelp;

  /// No description provided for @postPublished.
  ///
  /// In en, this message translates to:
  /// **'Your post is in the hive.'**
  String get postPublished;

  /// No description provided for @postTitle.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get postTitle;

  /// No description provided for @postUpdated.
  ///
  /// In en, this message translates to:
  /// **'Post updated.'**
  String get postUpdated;

  /// No description provided for @prelovedFrom.
  ///
  /// In en, this message translates to:
  /// **'Pre-loved books from {username}'**
  String prelovedFrom(String username);

  /// No description provided for @previousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get previousPage;

  /// No description provided for @pricePerMonth.
  ///
  /// In en, this message translates to:
  /// **'{price} DZD/month'**
  String pricePerMonth(String price);

  /// No description provided for @priceTotal.
  ///
  /// In en, this message translates to:
  /// **'{price} DZD total'**
  String priceTotal(String price);

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @privateLabel.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get privateLabel;

  /// No description provided for @privateNote.
  ///
  /// In en, this message translates to:
  /// **'Private note'**
  String get privateNote;

  /// No description provided for @progressSaved.
  ///
  /// In en, this message translates to:
  /// **'Progress saved: page {page} of {total}.'**
  String progressSaved(int page, int total);

  /// No description provided for @bookNotSpecified.
  ///
  /// In en, this message translates to:
  /// **'Book not specified'**
  String get bookNotSpecified;

  /// No description provided for @proposalNotFound.
  ///
  /// In en, this message translates to:
  /// **'This proposal is no longer available.'**
  String get proposalNotFound;

  /// No description provided for @proposalPublishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Proposal published'**
  String get proposalPublishedTitle;

  /// No description provided for @proposalSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Proposal sent'**
  String get proposalSentTitle;

  /// No description provided for @proposeExchange.
  ///
  /// In en, this message translates to:
  /// **'Propose an Exchange'**
  String get proposeExchange;

  /// No description provided for @proposeExchangeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose what you\'ll offer and say hello.'**
  String get proposeExchangeSubtitle;

  /// No description provided for @proposeExchangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Propose an exchange'**
  String get proposeExchangeTitle;

  /// No description provided for @proposedExchange.
  ///
  /// In en, this message translates to:
  /// **'Proposed an exchange'**
  String get proposedExchange;

  /// No description provided for @publishExchange.
  ///
  /// In en, this message translates to:
  /// **'Publish exchange proposal'**
  String get publishExchange;

  /// No description provided for @publishSale.
  ///
  /// In en, this message translates to:
  /// **'Publish listing'**
  String get publishSale;

  /// No description provided for @readAgain.
  ///
  /// In en, this message translates to:
  /// **'Read again'**
  String get readAgain;

  /// No description provided for @readerNotFound.
  ///
  /// In en, this message translates to:
  /// **'Reader not found'**
  String get readerNotFound;

  /// No description provided for @readerOfferedFor.
  ///
  /// In en, this message translates to:
  /// **'{name} offered {offered} for {wanted}'**
  String readerOfferedFor(String name, String offered, String wanted);

  /// No description provided for @readerRatings.
  ///
  /// In en, this message translates to:
  /// **'Reader ratings'**
  String get readerRatings;

  /// No description provided for @readersCanPropose.
  ///
  /// In en, this message translates to:
  /// **'Readers can now propose a book swap. We\'ll let you know when an offer arrives.'**
  String get readersCanPropose;

  /// No description provided for @readingDeadline.
  ///
  /// In en, this message translates to:
  /// **'Reading deadline'**
  String get readingDeadline;

  /// No description provided for @readingEyebrow.
  ///
  /// In en, this message translates to:
  /// **'BETWEEN THE PAGES'**
  String get readingEyebrow;

  /// No description provided for @receivedTab.
  ///
  /// In en, this message translates to:
  /// **'Received · {n}'**
  String receivedTab(int n);

  /// No description provided for @receivedYourOffer.
  ///
  /// In en, this message translates to:
  /// **'Received your offer'**
  String get receivedYourOffer;

  /// No description provided for @removeBookQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove this book?'**
  String get removeBookQuestion;

  /// No description provided for @removeBookWarning.
  ///
  /// In en, this message translates to:
  /// **'Your progress, rating and notes for this book will be deleted from your library.'**
  String get removeBookWarning;

  /// No description provided for @removeFromLibrary.
  ///
  /// In en, this message translates to:
  /// **'Remove from my library'**
  String get removeFromLibrary;

  /// No description provided for @removeLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeLabel;

  /// No description provided for @removePicture.
  ///
  /// In en, this message translates to:
  /// **'Remove picture'**
  String get removePicture;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Report sent. This post is hidden from your feed.'**
  String get reportSent;

  /// No description provided for @resendLink.
  ///
  /// In en, this message translates to:
  /// **'Resend link'**
  String get resendLink;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @reviewPosted.
  ///
  /// In en, this message translates to:
  /// **'Review posted.'**
  String get reviewPosted;

  /// No description provided for @reviewReader.
  ///
  /// In en, this message translates to:
  /// **'Review {name}'**
  String reviewReader(String name);

  /// No description provided for @reviewReaderHelp.
  ///
  /// In en, this message translates to:
  /// **'Share your experience after a purchase or an exchange.'**
  String get reviewReaderHelp;

  /// No description provided for @reviewReaderHint.
  ///
  /// In en, this message translates to:
  /// **'Was the book as described? Was the reader easy to reach?'**
  String get reviewReaderHint;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// No description provided for @saveNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Save new password'**
  String get saveNewPassword;

  /// No description provided for @saveNote.
  ///
  /// In en, this message translates to:
  /// **'Save Note'**
  String get saveNote;

  /// No description provided for @searchFinishedHint.
  ///
  /// In en, this message translates to:
  /// **'Search finished books'**
  String get searchFinishedHint;

  /// No description provided for @searchNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Search your notes'**
  String get searchNotesHint;

  /// No description provided for @searchOpenLibrary.
  ///
  /// In en, this message translates to:
  /// **'Search Open Library'**
  String get searchOpenLibrary;

  /// No description provided for @searchReadingHint.
  ///
  /// In en, this message translates to:
  /// **'Search current reads'**
  String get searchReadingHint;

  /// No description provided for @searchSavedHint.
  ///
  /// In en, this message translates to:
  /// **'Search saved books'**
  String get searchSavedHint;

  /// No description provided for @selectTextToBlur.
  ///
  /// In en, this message translates to:
  /// **'Select the words to blur first.'**
  String get selectTextToBlur;

  /// No description provided for @selectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get selectedLabel;

  /// No description provided for @sendLabel.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sendLabel;

  /// No description provided for @sendProposal.
  ///
  /// In en, this message translates to:
  /// **'Send exchange proposal'**
  String get sendProposal;

  /// No description provided for @sendVerificationLink.
  ///
  /// In en, this message translates to:
  /// **'Send verification link'**
  String get sendVerificationLink;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending...'**
  String get sending;

  /// No description provided for @sentTab.
  ///
  /// In en, this message translates to:
  /// **'Sent · {n}'**
  String sentTab(int n);

  /// No description provided for @setFinishByDate.
  ///
  /// In en, this message translates to:
  /// **'Set finish-by date'**
  String get setFinishByDate;

  /// No description provided for @shareLabel.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareLabel;

  /// No description provided for @shareOnBookPage.
  ///
  /// In en, this message translates to:
  /// **'Share on the book\'s page'**
  String get shareOnBookPage;

  /// No description provided for @shareToCommunity.
  ///
  /// In en, this message translates to:
  /// **'Post to the community'**
  String get shareToCommunity;

  /// No description provided for @sharedLabel.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get sharedLabel;

  /// No description provided for @sharedNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes from readers'**
  String get sharedNotesTitle;

  /// No description provided for @shelvesTakingBreather.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s shelves are taking a breather. Visit their profile or explore other readers\' books.'**
  String shelvesTakingBreather(String name);

  /// No description provided for @sortPage.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get sortPage;

  /// No description provided for @sponsoredLabel.
  ///
  /// In en, this message translates to:
  /// **'Sponsored'**
  String get sponsoredLabel;

  /// No description provided for @startReading.
  ///
  /// In en, this message translates to:
  /// **'Start reading'**
  String get startReading;

  /// No description provided for @startedOn.
  ///
  /// In en, this message translates to:
  /// **'Started {date}'**
  String startedOn(String date);

  /// No description provided for @statusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusLabel;

  /// No description provided for @storeOf.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s Store'**
  String storeOf(String name);

  /// No description provided for @swapAccepted.
  ///
  /// In en, this message translates to:
  /// **'Exchange accepted'**
  String get swapAccepted;

  /// No description provided for @swapDeclined.
  ///
  /// In en, this message translates to:
  /// **'Exchange declined'**
  String get swapDeclined;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// No description provided for @typeBookDetails.
  ///
  /// In en, this message translates to:
  /// **'Type the details myself'**
  String get typeBookDetails;

  /// No description provided for @unreadLabel.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get unreadLabel;

  /// No description provided for @usernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get usernameLabel;

  /// No description provided for @usernameRule.
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 30 letters, numbers, dots or underscores.'**
  String get usernameRule;

  /// No description provided for @verificationSentTo.
  ///
  /// In en, this message translates to:
  /// **'Link sent to'**
  String get verificationSentTo;

  /// No description provided for @viewExchangeProposals.
  ///
  /// In en, this message translates to:
  /// **'View exchange proposals'**
  String get viewExchangeProposals;

  /// No description provided for @viewProposal.
  ///
  /// In en, this message translates to:
  /// **'View proposal'**
  String get viewProposal;

  /// No description provided for @viewPublicProfile.
  ///
  /// In en, this message translates to:
  /// **'View public profile'**
  String get viewPublicProfile;

  /// No description provided for @viewStoreOf.
  ///
  /// In en, this message translates to:
  /// **'View {name}\'s Store'**
  String viewStoreOf(String name);

  /// No description provided for @viewStoreShort.
  ///
  /// In en, this message translates to:
  /// **'View store'**
  String get viewStoreShort;

  /// No description provided for @viewYourOffer.
  ///
  /// In en, this message translates to:
  /// **'View your offer'**
  String get viewYourOffer;

  /// No description provided for @wantEyebrow.
  ///
  /// In en, this message translates to:
  /// **'YOUR NEXT ADVENTURES'**
  String get wantEyebrow;

  /// No description provided for @withdrawOffer.
  ///
  /// In en, this message translates to:
  /// **'Withdraw my offer'**
  String get withdrawOffer;

  /// No description provided for @writeComment.
  ///
  /// In en, this message translates to:
  /// **'Write a comment...'**
  String get writeComment;

  /// No description provided for @writeSomethingFirst.
  ///
  /// In en, this message translates to:
  /// **'Write something or add a picture first.'**
  String get writeSomethingFirst;

  /// No description provided for @youGiveYourCopy.
  ///
  /// In en, this message translates to:
  /// **'You give · Your copy'**
  String get youGiveYourCopy;

  /// No description provided for @youLabel.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get youLabel;

  /// No description provided for @youOfferedFor.
  ///
  /// In en, this message translates to:
  /// **'You offered {offered} for {wanted}'**
  String youOfferedFor(String offered, String wanted);

  /// No description provided for @youReceiveFrom.
  ///
  /// In en, this message translates to:
  /// **'You receive · From {name}'**
  String youReceiveFrom(String name);

  /// No description provided for @youWouldReceive.
  ///
  /// In en, this message translates to:
  /// **'You\'d receive {book}'**
  String youWouldReceive(String book);

  /// No description provided for @yourNote.
  ///
  /// In en, this message translates to:
  /// **'Your note'**
  String get yourNote;

  /// No description provided for @yourPostsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your posts will appear here once you share with the hive.'**
  String get yourPostsEmpty;

  /// No description provided for @yourPostsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Everything you shared with the hive'**
  String get yourPostsSubtitle;

  /// No description provided for @yourPostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your posts'**
  String get yourPostsTitle;

  /// No description provided for @termsBody.
  ///
  /// In en, this message translates to:
  /// **'BookHive is a place for readers to track their books, share thoughts and pass books on to each other. By using the app you agree to these terms.\n\nYour account. Give correct information and keep your password to yourself. You are responsible for what is done with your account.\n\nWhat you share. You keep the rights to your posts, reviews, notes and photos. You allow BookHive to show them to other readers in the app. Do not share anything that is illegal, insulting, misleading, or that belongs to someone else.\n\nBuying, selling and exchanging. BookHive lets readers find each other. It is not part of the sale or the exchange, takes no payment for books and does not deliver them. Describe your books honestly, and agree on price, handover and payment directly with the other reader.\n\nPackages. Premium and advertising packages are ordered in the app and start once the BookHive team has confirmed your payment. They end on the date shown in the app and do not renew by themselves.\n\nReports. Readers can report posts. The BookHive team can remove content or close accounts that break these terms.\n\nChanges. If these terms change, the new version is shown on this page.'**
  String get termsBody;

  /// No description provided for @privacyBody.
  ///
  /// In en, this message translates to:
  /// **'This page explains what BookHive keeps about you and who can see it.\n\nWhat we keep. Your name, username, email, and the phone number, city, photo, bio and favorite genres you choose to add. Also your shelves, reading progress, notes, goals, ratings, posts, listings, exchange offers and package orders.\n\nWhat other readers see. Your name, username, photo, bio, city, favorite genres, finished books, reviews, posts, shared notes and listings.\n\nWhat stays private. Your email, private notes, goals, page progress, saved books and saved listings are visible only to you.\n\nYour phone number. It is shown to signed-in readers on books you list for sale, and to a reader whose exchange you accept.\n\nServices we use. Data is stored with Supabase. Notifications are sent with Firebase Cloud Messaging. When you look for a new book, the title you type is sent to Open Library.\n\nOn your device. The app keeps a copy of your library and goals so that it opens offline.\n\nYour choices. You can change your profile and delete your notes, posts, listings and shelves in the app. To delete your whole account, contact the BookHive team.'**
  String get privacyBody;

  /// No description provided for @errorOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get errorOffline;

  /// No description provided for @errorWrongLogin.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password.'**
  String get errorWrongLogin;

  /// No description provided for @errorEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email first. Check your inbox.'**
  String get errorEmailNotConfirmed;

  /// No description provided for @errorEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'An account already uses this email.'**
  String get errorEmailTaken;

  /// No description provided for @errorUsernameTaken.
  ///
  /// In en, this message translates to:
  /// **'This username is already taken.'**
  String get errorUsernameTaken;

  /// No description provided for @errorTooManyTries.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a minute and try again.'**
  String get errorTooManyTries;

  /// No description provided for @errorSamePassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a password you have not used before.'**
  String get errorSamePassword;

  /// No description provided for @errorSignIn.
  ///
  /// In en, this message translates to:
  /// **'Log in again to continue.'**
  String get errorSignIn;

  /// No description provided for @errorNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to do this.'**
  String get errorNotAllowed;

  /// No description provided for @errorProposalAnswered.
  ///
  /// In en, this message translates to:
  /// **'This proposal was already answered.'**
  String get errorProposalAnswered;

  /// No description provided for @errorNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This book is no longer available.'**
  String get errorNotAvailable;

  /// No description provided for @errorOfferPending.
  ///
  /// In en, this message translates to:
  /// **'You already have an offer waiting for this book.'**
  String get errorOfferPending;

  /// No description provided for @errorAlreadyForSale.
  ///
  /// In en, this message translates to:
  /// **'You already have this book listed for sale. Change or remove that listing first.'**
  String get errorAlreadyForSale;

  /// No description provided for @errorAlreadyForExchange.
  ///
  /// In en, this message translates to:
  /// **'You already have this book listed for exchange. Change or remove that listing first.'**
  String get errorAlreadyForExchange;

  /// No description provided for @storeOwnerSale.
  ///
  /// In en, this message translates to:
  /// **'Store owner · Sale'**
  String get storeOwnerSale;

  /// No description provided for @storeOwnerExchange.
  ///
  /// In en, this message translates to:
  /// **'Store owner · Exchange'**
  String get storeOwnerExchange;

  /// No description provided for @storeOwnerBoth.
  ///
  /// In en, this message translates to:
  /// **'Store owner · Sale & exchange'**
  String get storeOwnerBoth;

  /// No description provided for @notRatedYet.
  ///
  /// In en, this message translates to:
  /// **'Not rated yet'**
  String get notRatedYet;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @starsCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 star} other{{n} stars}}'**
  String starsCount(int n);

  /// No description provided for @likesCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 like} other{{n} likes}}'**
  String likesCount(int n);

  /// No description provided for @addGoalBook.
  ///
  /// In en, this message translates to:
  /// **'Add a book'**
  String get addGoalBook;

  /// No description provided for @noGoalBooksToAdd.
  ///
  /// In en, this message translates to:
  /// **'No books to add. Save a book as Want to Read, and it will appear here.'**
  String get noGoalBooksToAdd;

  /// No description provided for @finishDayReminder.
  ///
  /// In en, this message translates to:
  /// **'Today is the day you planned to finish {book}.'**
  String finishDayReminder(String book);

  /// No description provided for @myAdsTitle.
  ///
  /// In en, this message translates to:
  /// **'My ads'**
  String get myAdsTitle;

  /// No description provided for @myAdsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show your books or your store to readers across BookHive.'**
  String get myAdsSubtitle;

  /// No description provided for @adsLiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {max} ads live'**
  String adsLiveCount(int count, int max);

  /// No description provided for @createAd.
  ///
  /// In en, this message translates to:
  /// **'Create an ad'**
  String get createAd;

  /// No description provided for @editAdTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit your ad'**
  String get editAdTitle;

  /// No description provided for @adsFull.
  ///
  /// In en, this message translates to:
  /// **'You can have 3 live ads. Pause or delete one to add another.'**
  String get adsFull;

  /// No description provided for @noAdsTitle.
  ///
  /// In en, this message translates to:
  /// **'No ads yet'**
  String get noAdsTitle;

  /// No description provided for @noAdsText.
  ///
  /// In en, this message translates to:
  /// **'Your first ad goes live as soon as you publish it.'**
  String get noAdsText;

  /// No description provided for @adsPackageNeededTitle.
  ///
  /// In en, this message translates to:
  /// **'Advertise on BookHive'**
  String get adsPackageNeededTitle;

  /// No description provided for @adsPackageNeededText.
  ///
  /// In en, this message translates to:
  /// **'With an active Advertising package you can have up to 3 live ads on Home, in Search, in the Store and in Community. Each ad opens one of your listings or your store. Ads you already made stay saved here.'**
  String get adsPackageNeededText;

  /// No description provided for @adOptions.
  ///
  /// In en, this message translates to:
  /// **'Ad options'**
  String get adOptions;

  /// No description provided for @adSeeBook.
  ///
  /// In en, this message translates to:
  /// **'See the book'**
  String get adSeeBook;

  /// No description provided for @adOpenStore.
  ///
  /// In en, this message translates to:
  /// **'Visit the store'**
  String get adOpenStore;

  /// No description provided for @adStatusLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get adStatusLive;

  /// No description provided for @adStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get adStatusPaused;

  /// No description provided for @adStatusEnded.
  ///
  /// In en, this message translates to:
  /// **'Package ended'**
  String get adStatusEnded;

  /// No description provided for @adStatusEndedHelp.
  ///
  /// In en, this message translates to:
  /// **'This ad returns when you renew the Advertising package.'**
  String get adStatusEndedHelp;

  /// No description provided for @adStatusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Book not available'**
  String get adStatusUnavailable;

  /// No description provided for @adStatusUnavailableHelp.
  ///
  /// In en, this message translates to:
  /// **'The book is sold, reserved or removed. Edit the ad to choose another one.'**
  String get adStatusUnavailableHelp;

  /// No description provided for @adStatusBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get adStatusBlocked;

  /// No description provided for @adStatusBlockedHelp.
  ///
  /// In en, this message translates to:
  /// **'The BookHive team stopped this ad.'**
  String get adStatusBlockedHelp;

  /// No description provided for @pauseAd.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseAd;

  /// No description provided for @resumeAd.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeAd;

  /// No description provided for @adPaused.
  ///
  /// In en, this message translates to:
  /// **'Ad paused.'**
  String get adPaused;

  /// No description provided for @adResumed.
  ///
  /// In en, this message translates to:
  /// **'Ad resumed.'**
  String get adResumed;

  /// No description provided for @deleteAd.
  ///
  /// In en, this message translates to:
  /// **'Delete ad'**
  String get deleteAd;

  /// No description provided for @deleteAdQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this ad?'**
  String get deleteAdQuestion;

  /// No description provided for @deleteAdWarning.
  ///
  /// In en, this message translates to:
  /// **'Readers will no longer see it. You cannot undo this.'**
  String get deleteAdWarning;

  /// No description provided for @adDeleted.
  ///
  /// In en, this message translates to:
  /// **'Ad deleted.'**
  String get adDeleted;

  /// No description provided for @adPublished.
  ///
  /// In en, this message translates to:
  /// **'Your ad is live.'**
  String get adPublished;

  /// No description provided for @adSaved.
  ///
  /// In en, this message translates to:
  /// **'Ad saved.'**
  String get adSaved;

  /// No description provided for @adNotFound.
  ///
  /// In en, this message translates to:
  /// **'This ad no longer exists.'**
  String get adNotFound;

  /// No description provided for @adFormHelp.
  ///
  /// In en, this message translates to:
  /// **'Your ad goes live as soon as you publish it.'**
  String get adFormHelp;

  /// No description provided for @adOpensLabel.
  ///
  /// In en, this message translates to:
  /// **'What does it open?'**
  String get adOpensLabel;

  /// No description provided for @adOpensListing.
  ///
  /// In en, this message translates to:
  /// **'One of my listings'**
  String get adOpensListing;

  /// No description provided for @adOpensStore.
  ///
  /// In en, this message translates to:
  /// **'My store'**
  String get adOpensStore;

  /// No description provided for @adChooseListing.
  ///
  /// In en, this message translates to:
  /// **'Choose a listing'**
  String get adChooseListing;

  /// No description provided for @adNoListings.
  ///
  /// In en, this message translates to:
  /// **'You have no available listing. Add a book first, or advertise your store.'**
  String get adNoListings;

  /// No description provided for @adTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get adTitleLabel;

  /// No description provided for @adTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Your next favourite book'**
  String get adTitleHint;

  /// No description provided for @adBodyLabel.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get adBodyLabel;

  /// No description provided for @adBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Tell readers why they will love it.'**
  String get adBodyHint;

  /// No description provided for @adImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get adImageLabel;

  /// No description provided for @adImageHelp.
  ///
  /// In en, this message translates to:
  /// **'The photo of the listing is used unless you add your own.'**
  String get adImageHelp;

  /// No description provided for @adStoreNeedsPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo to advertise your store.'**
  String get adStoreNeedsPhoto;

  /// No description provided for @adMyPhoto.
  ///
  /// In en, this message translates to:
  /// **'Use my own photo'**
  String get adMyPhoto;

  /// No description provided for @adChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get adChangePhoto;

  /// No description provided for @adListingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Use the listing photo'**
  String get adListingPhoto;

  /// No description provided for @adPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get adPreview;

  /// No description provided for @publishAd.
  ///
  /// In en, this message translates to:
  /// **'Publish ad'**
  String get publishAd;

  /// No description provided for @saveAd.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveAd;

  /// No description provided for @reportAd.
  ///
  /// In en, this message translates to:
  /// **'Report ad'**
  String get reportAd;

  /// No description provided for @reportAdQuestion.
  ///
  /// In en, this message translates to:
  /// **'Why are you reporting this ad? It will also be hidden for you.'**
  String get reportAdQuestion;

  /// No description provided for @reportAdMisleading.
  ///
  /// In en, this message translates to:
  /// **'Fake or misleading'**
  String get reportAdMisleading;

  /// No description provided for @reportAdOffensive.
  ///
  /// In en, this message translates to:
  /// **'Offensive or inappropriate'**
  String get reportAdOffensive;

  /// No description provided for @reportAdNotInterested.
  ///
  /// In en, this message translates to:
  /// **'I don’t want to see this ad'**
  String get reportAdNotInterested;

  /// No description provided for @reportAdSent.
  ///
  /// In en, this message translates to:
  /// **'Report sent. This ad is hidden for you.'**
  String get reportAdSent;

  /// No description provided for @houseAdTitle.
  ///
  /// In en, this message translates to:
  /// **'Your ad here'**
  String get houseAdTitle;

  /// No description provided for @houseAdText.
  ///
  /// In en, this message translates to:
  /// **'Show your books or your store to every reader.'**
  String get houseAdText;

  /// No description provided for @houseAdButton.
  ///
  /// In en, this message translates to:
  /// **'See the Advertising package'**
  String get houseAdButton;

  /// No description provided for @housePremiumTitle.
  ///
  /// In en, this message translates to:
  /// **'Read without ads'**
  String get housePremiumTitle;

  /// No description provided for @housePremiumText.
  ///
  /// In en, this message translates to:
  /// **'Premium Basic turns off every ad.'**
  String get housePremiumText;

  /// No description provided for @housePremiumButton.
  ///
  /// In en, this message translates to:
  /// **'See Premium Basic'**
  String get housePremiumButton;

  /// No description provided for @featuredLabel.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get featuredLabel;

  /// No description provided for @packageBasicNow.
  ///
  /// In en, this message translates to:
  /// **'Ads are off.'**
  String get packageBasicNow;

  /// No description provided for @packagePlusNow.
  ///
  /// In en, this message translates to:
  /// **'Ads are off and your books are featured.'**
  String get packagePlusNow;

  /// No description provided for @errorNeedsAdvertising.
  ///
  /// In en, this message translates to:
  /// **'You need an active Advertising package for this.'**
  String get errorNeedsAdvertising;

  /// No description provided for @errorAdListing.
  ///
  /// In en, this message translates to:
  /// **'Choose one of your available listings.'**
  String get errorAdListing;

  /// No description provided for @errorNotReady.
  ///
  /// In en, this message translates to:
  /// **'This is not available yet. Try again later.'**
  String get errorNotReady;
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
