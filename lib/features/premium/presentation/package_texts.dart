import 'package:flutter/material.dart';
import '../../../core/models/package_model.dart';
import '../../../l10n/app_localizations.dart';

extension PackageTexts on BookHivePackage {
  IconData get icon => switch (this) {
        BookHivePackage.basic => Icons.menu_book_outlined,
        BookHivePackage.plus => Icons.storefront_outlined,
        BookHivePackage.advertising => Icons.campaign_outlined,
      };

  String title(AppLocalizations l10n) => switch (this) {
        BookHivePackage.basic => l10n.packageBasic,
        BookHivePackage.plus => l10n.packagePlus,
        BookHivePackage.advertising => l10n.packageAdvertising,
      };

  String tagline(AppLocalizations l10n) => switch (this) {
        BookHivePackage.basic => l10n.packageBasicTagline,
        BookHivePackage.plus => l10n.packagePlusTagline,
        BookHivePackage.advertising => l10n.packageAdvertisingTagline,
      };

  String? details(AppLocalizations l10n) => switch (this) {
        BookHivePackage.basic => null,
        BookHivePackage.plus => l10n.packagePlusDetails,
        BookHivePackage.advertising => l10n.packageAdvertisingDetails,
      };
}

String packageDuration(AppLocalizations l10n, int months) => switch (months) {
      1 => l10n.durationMonthly,
      12 => l10n.durationYearly,
      _ => l10n.durationMonths(months),
    };
