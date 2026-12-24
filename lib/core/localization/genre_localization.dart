import '../../l10n/app_localizations.dart';

/// Genres and languages are stored in English and translated for display.
String localizedGenre(AppLocalizations l10n, String genre) => switch (genre) {
      'All genres' => l10n.filterAllGenres,
      'For you' => l10n.categoryForYou,
      'Fiction' => l10n.categoryFiction,
      'Romance' => l10n.categoryRomance,
      'Mystery' => l10n.categoryMystery,
      'Fantasy' => l10n.categoryFantasy,
      'Nonfiction' => l10n.categoryNonfiction,
      'Contemporary' => l10n.categoryContemporary,
      'Historical' => l10n.categoryHistorical,
      'Satire' => l10n.categorySatire,
      _ => genre,
    };

String localizedLanguage(AppLocalizations l10n, String language) =>
    switch (language) {
      'All languages' => l10n.filterAllLanguages,
      'English' => l10n.bookLanguageEnglish,
      'French' => l10n.bookLanguageFrench,
      'Arabic' => l10n.bookLanguageArabic,
      _ => language,
    };
