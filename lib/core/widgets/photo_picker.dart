import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../services/media_service.dart';
import 'snack_bar.dart';

/// Opens the gallery and tells the reader when a photo cannot be used.
Future<PickedPhoto?> pickPhotoOrExplain(
  BuildContext context, {
  double maxWidth = 1600,
}) async {
  final l10n = AppLocalizations.of(context);
  String problem;
  try {
    return await MediaService.pick(maxWidth: maxWidth);
  } on UnsupportedPhotoException {
    problem = l10n.chooseImageFormat;
  } on PhotoTooLargeException {
    problem = l10n.photoTooLarge;
  } on Exception {
    problem = l10n.couldNotOpenPhotos;
  }
  if (context.mounted) MySnackBar.showError(context, problem);
  return null;
}
