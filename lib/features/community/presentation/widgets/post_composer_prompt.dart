import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import 'add_post_bottom_sheet.dart';

/// "Share something with the hive..."
class PostComposerPrompt extends StatelessWidget {
  const PostComposerPrompt({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.select((AuthBloc bloc) => bloc.state.user);
    return HiveCard(
      onTap: () => showAddPostBottomSheet(context),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          HexAvatar(
            initials: user?.initials ?? 'BH',
            size: 38,
            imageUrl: user?.avatarUrl,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: context.surfaceAltColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context).shareWithHiveHint,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: context.accentText,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
