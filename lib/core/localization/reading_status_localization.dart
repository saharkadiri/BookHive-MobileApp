import '../../core/models/library_entry_model.dart';
import '../../l10n/app_localizations.dart';

String localizedReadingStatus(AppLocalizations l10n, ReadingStatus status) =>
    switch (status) {
      ReadingStatus.reading => l10n.statusReading,
      ReadingStatus.finished => l10n.statusFinished,
      ReadingStatus.wantToRead => l10n.statusWantToRead,
    };

String localizedReadingShelf(AppLocalizations l10n, ReadingStatus status) =>
    switch (status) {
      ReadingStatus.reading => l10n.shelfCurrentlyReading,
      ReadingStatus.finished => l10n.shelfFinishedReading,
      ReadingStatus.wantToRead => l10n.shelfWantToRead,
    };

String localizedPace(AppLocalizations l10n, ReadingPace pace) => switch (pace) {
      ReadingPace.active => l10n.bookInProgress,
      ReadingPace.paused => l10n.bookPaused,
      ReadingPace.abandoned => l10n.bookAbandoned,
    };
