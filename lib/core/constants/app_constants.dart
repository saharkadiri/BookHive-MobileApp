class AppDimensions {
  const AppDimensions._();

  static const double radiusLg = 18;
  static const double radiusPill = 999;

  static const double buttonHeight = 52;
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
