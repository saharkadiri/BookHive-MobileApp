import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/book_repository.dart';

/// Notes and quotes readers shared from their reading journal.
class SharedNotesSection extends StatelessWidget {
  final Future<List<SharedNote>> notes;
  const SharedNotesSection({super.key, required this.notes});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return FutureBuilder<List<SharedNote>>(
      future: notes,
      builder: (context, snapshot) {
        final items = snapshot.data ?? const <SharedNote>[];
        if (items.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Text(l10n.sharedNotesTitle, style: text.titleLarge),
            const SizedBox(height: 10),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: HiveCard(
                  onTap: () =>
                      context.push(AppRoutes.userInfoPath(item.authorId)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HexAvatar(
                          initials: initialsOf(item.authorName), size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.authorName, style: text.titleSmall),
                            const SizedBox(height: 4),
                            Text(
                              '“${item.note.text}”',
                              style: text.bodyMedium?.copyWith(
                                fontFamily: AppFonts.serif,
                                fontFamilyFallback: const [AppFonts.arabic],
                                fontStyle: FontStyle.italic,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (item.note.pageNumber != null)
                                  l10n.pageLabel(item.note.pageNumber!),
                                relativeDate(context, item.note.createdAt),
                              ].join(' · '),
                              style: text.bodySmall
                                  ?.copyWith(color: context.accentText),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
