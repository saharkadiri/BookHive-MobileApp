class AppDimensions {
  const AppDimensions._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;

  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 18;
  static const double radiusPill = 999;

  static const double buttonHeight = 52;
  static const double screenPadding = 16;
}

class AppGenres {
  const AppGenres._();

  static const List<String> homeFilters = [
    'For you',
    'Fiction',
    'Romance',
    'Mystery',
    'Fantasy',
    'Nonfiction',
  ];

  static const List<String> bookCategories = [
    'Fiction',
    'Contemporary',
    'Romance',
    'Fantasy',
    'Mystery',
    'Historical',
    'Nonfiction',
    'Satire',
  ];

  static const List<String> bookLanguages = ['English', 'French', 'Arabic'];

  static const List<String> bookFormats = ['Paperback', 'Hardcover'];

  static const List<String> bookConditions = [
    'New',
    'Like new',
    'Good',
    'Fair',
  ];
}
