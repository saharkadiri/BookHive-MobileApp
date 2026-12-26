import '../../l10n/app_localizations.dart';

String localizedError(AppLocalizations l10n, String message) {
  final text = message.toLowerCase();
  bool has(String part) => text.contains(part);

  if (has('no connection')) return l10n.errorOffline;
  if (has('needs its number of pages')) return l10n.errorNeedsPages;
  if (has('active advertising package')) return l10n.errorNeedsAdvertising;
  if (has('already have 3 live ads')) return l10n.adsFull;
  if (has('active listings for this ad')) return l10n.errorAdListing;
  if (has('could not find the')) return l10n.errorNotReady;
  if (has('invalid login credentials')) return l10n.errorWrongLogin;
  if (has('email not confirmed')) return l10n.errorEmailNotConfirmed;
  if (has('account with this email already exists')) {
    return l10n.accountAlreadyExists;
  }
  if (has('username') && (has('taken') || has('duplicate'))) {
    return l10n.errorUsernameTaken;
  }
  if (has('rate limit') || has('for security purposes')) {
    return l10n.errorTooManyTries;
  }
  if (has('different from the old password')) return l10n.errorSamePassword;
  if (has('sign in') || has('jwt expired')) return l10n.errorSignIn;
  if (has('row-level security') || has('permission denied')) {
    return l10n.errorNotAllowed;
  }
  if (has('proposal was already answered') ||
      has('can no longer be withdrawn')) {
    return l10n.errorProposalAnswered;
  }
  if (has('no longer') || has('not available any more')) {
    return l10n.errorNotAvailable;
  }
  if (has('already have an offer')) return l10n.errorOfferPending;
  if (has('already have this book listed for sale')) {
    return l10n.errorAlreadyForSale;
  }
  if (has('already have this book listed for exchange')) {
    return l10n.errorAlreadyForExchange;
  }
  return message;
}
