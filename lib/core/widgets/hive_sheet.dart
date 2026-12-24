import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// Opens a bottom sheet over the whole screen, navigation bar included.
/// It scrolls, and stays above the keyboard.
Future<T?> showHiveSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Builder(builder: builder),
        ),
      ),
    ),
  );
}

/// A sheet title with "Cancel" on the other side.
class HiveSheetHeader extends StatelessWidget {
  final String title;
  const HiveSheetHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            AppLocalizations.of(context).cancel,
            style: TextStyle(
              color: context.accentText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// The large serif title and grey line that open store and library pages.
class HivePageTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String fontFamily;

  const HivePageTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.fontFamily = AppFonts.serif,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: text.headlineMedium?.copyWith(fontFamily: fontFamily)),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(subtitle!, style: text.bodySmall),
        ],
      ],
    );
  }
}
