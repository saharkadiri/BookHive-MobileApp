import 'package:flutter/material.dart';
import 'bookhive_artwork.dart';
import 'hive_button.dart';
import '../../l10n/app_localizations.dart';

/// Named MVP empty state variants (Screen 11 + Screens 29-33).
enum HiveEmptyVariant {
  noBooksSearch, // Screen 11
  emptyMyStore, // Screen 29
  noAvailableBooks, // Screen 30
  noExchangeListings, // Screen 31
  noExchangeProposals, // Screen 32
  noSaleListings, // Screen 33
  noFinishedBooks, // Finished search empty
}

/// ONE reusable bee empty-state component powering every empty screen in the app.
class HiveEmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? primaryLabel;
  final VoidCallback? onPrimaryTap;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryTap;
  final String? tertiaryLabel;
  final VoidCallback? onTertiaryTap;

  const HiveEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.primaryLabel,
    this.onPrimaryTap,
    this.secondaryLabel,
    this.onSecondaryTap,
    this.tertiaryLabel,
    this.onTertiaryTap,
  });

  factory HiveEmptyState.variant(
    HiveEmptyVariant variant, {
    Key? key,
    VoidCallback? onPrimaryTap,
    VoidCallback? onSecondaryTap,
    VoidCallback? onTertiaryTap,
  }) {
    switch (variant) {
      case HiveEmptyVariant.noBooksSearch:
        return HiveEmptyState(
          key: key,
          title: 'No books just yet',
          subtitle:
              "Try another title or author. There's a new story waiting to find you.",
          primaryLabel: onPrimaryTap != null ? 'Clear search' : null,
          onPrimaryTap: onPrimaryTap,
        );
      case HiveEmptyVariant.emptyMyStore:
        return HiveEmptyState(
          key: key,
          title: 'Your shelves are ready',
          subtitle:
              'List a book for sale or publish an exchange proposal to get started.',
          primaryLabel: 'Add a Book for Sale',
          onPrimaryTap: onPrimaryTap,
          secondaryLabel: 'Add an Exchange Proposal',
          onSecondaryTap: onSecondaryTap,
          tertiaryLabel: 'Browse the Store',
          onTertiaryTap: onTertiaryTap,
        );
      case HiveEmptyVariant.noAvailableBooks:
        return HiveEmptyState(
          key: key,
          title: 'No available books',
          subtitle:
              'These shelves are taking a breather. Explore books from other readers.',
          primaryLabel: onPrimaryTap != null ? 'Browse the Store' : null,
          onPrimaryTap: onPrimaryTap,
          secondaryLabel: onSecondaryTap != null ? 'View public profile' : null,
          onSecondaryTap: onSecondaryTap,
        );
      case HiveEmptyVariant.noExchangeListings:
        return HiveEmptyState(
          key: key,
          title: 'No books available for exchange',
          subtitle:
              'Publish an exchange proposal and discover a new story through another reader.',
          primaryLabel: 'Add an Exchange Proposal',
          onPrimaryTap: onPrimaryTap,
        );
      case HiveEmptyVariant.noExchangeProposals:
        return HiveEmptyState(
          key: key,
          title: 'No exchange proposals yet',
          subtitle:
              'Publish an exchange listing so readers can offer books from their shelves.',
          primaryLabel: 'Add an Exchange Proposal',
          onPrimaryTap: onPrimaryTap,
          secondaryLabel: 'Browse exchange books',
          onSecondaryTap: onSecondaryTap,
        );
      case HiveEmptyVariant.noSaleListings:
        return HiveEmptyState(
          key: key,
          title: 'No books listed for sale',
          subtitle:
              "Make room for your next read. Publish your first sale listing when you're ready.",
          primaryLabel: 'Add a Book for Sale',
          onPrimaryTap: onPrimaryTap,
        );
      case HiveEmptyVariant.noFinishedBooks:
        return HiveEmptyState(
          key: key,
          title: 'No books found',
          subtitle:
              'Try a different title, or adjust your search to return to your shelves.',
          primaryLabel: onPrimaryTap != null ? 'Clear search' : null,
          onPrimaryTap: onPrimaryTap,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isNoBooksSearch = title == 'No books just yet';
    final compactForKeyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 24,
          vertical: compactForKeyboard ? 8 : 28,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!compactForKeyboard) ...[
              const BookHiveBeeIllustration(size: 96),
              const SizedBox(height: 18),
            ],
            Text(
              isNoBooksSearch ? l10n.noBooksYetTitle : title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              isNoBooksSearch ? l10n.noBooksYetSubtitle : subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (primaryLabel != null && onPrimaryTap != null) ...[
              const SizedBox(height: 22),
              HiveButton(
                label: primaryLabel!,
                borderRadius: 14,
                onPressed: onPrimaryTap,
              ),
            ],
            if (secondaryLabel != null && onSecondaryTap != null) ...[
              const SizedBox(height: 10),
              HiveButton(
                label: secondaryLabel!,
                variant: HiveButtonVariant.outlined,
                borderRadius: 14,
                onPressed: onSecondaryTap,
              ),
            ],
            if (tertiaryLabel != null && onTertiaryTap != null) ...[
              const SizedBox(height: 10),
              HiveButton(
                label: tertiaryLabel!,
                variant: HiveButtonVariant.outlined,
                borderRadius: 14,
                onPressed: onTertiaryTap,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
