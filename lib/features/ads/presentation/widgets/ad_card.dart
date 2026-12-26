import 'package:flutter/material.dart';
import '../../../../core/models/ad_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/card_badge.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../l10n/app_localizations.dart';

class AdCard extends StatelessWidget {
  static const imageWidth = 84.0;
  static const imageHeight = 112.0;

  final AdModel ad;
  final Widget? image;
  final Widget? menu;
  final Widget? footer;
  final VoidCallback? onOpen;

  const AdCard({
    super.key,
    required this.ad,
    this.image,
    this.menu,
    this.footer,
    this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return HiveCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              image ?? AdImage(ad: ad),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CardBadge(label: l10n.sponsoredLabel),
                    const SizedBox(height: 6),
                    Text(ad.title, style: text.titleMedium),
                    const SizedBox(height: 4),
                    Text(ad.body, style: text.bodySmall),
                  ],
                ),
              ),
              if (menu != null) menu!,
            ],
          ),
          const SizedBox(height: 12),
          if (footer != null)
            footer!
          else
            HiveButton(
              label: ad.opens == AdTarget.store
                  ? l10n.adOpenStore
                  : l10n.adSeeBook,
              variant: HiveButtonVariant.outlined,
              height: 42,
              borderRadius: 12,
              onPressed: onOpen,
            ),
        ],
      ),
    );
  }
}

class AdImage extends StatelessWidget {
  final AdModel ad;
  const AdImage({super.key, required this.ad});

  @override
  Widget build(BuildContext context) {
    final book = ad.book;
    if (ad.imageUrl == null && book != null) {
      return BookCoverArt.book(
        book,
        width: AdCard.imageWidth,
        height: AdCard.imageHeight,
      );
    }
    return AdPhoto(
      child: ad.imageUrl == null
          ? null
          : Image.network(
              ad.imageUrl!,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
    );
  }
}

class AdPhoto extends StatelessWidget {
  final Widget? child;
  const AdPhoto({super.key, this.child});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: AdCard.imageWidth,
          height: AdCard.imageHeight,
          color: context.surfaceAltColor,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Icon(Icons.storefront_outlined, color: context.accentText),
              if (child != null) child!,
            ],
          ),
        ),
      );
}
