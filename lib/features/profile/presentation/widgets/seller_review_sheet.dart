import 'package:flutter/material.dart';
import '../../../../core/services/service_locator.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../core/widgets/star_rating_bar.dart';
import '../../../../l10n/app_localizations.dart';

/// Rate a reader after a purchase or an exchange. Returns true when saved.
Future<bool> showSellerReviewSheet(
  BuildContext context, {
  required String sellerId,
  required String name,
  int rating = 0,
  String comment = '',
}) async =>
    await showHiveSheet<bool>(
      context,
      builder: (_) => _SellerReviewSheet(
        sellerId: sellerId,
        name: name,
        rating: rating,
        comment: comment,
      ),
    ) ??
    false;

class _SellerReviewSheet extends StatefulWidget {
  final String sellerId;
  final String name;
  final int rating;
  final String comment;
  const _SellerReviewSheet({
    required this.sellerId,
    required this.name,
    required this.rating,
    required this.comment,
  });

  @override
  State<_SellerReviewSheet> createState() => _SellerReviewSheetState();
}

class _SellerReviewSheetState extends State<_SellerReviewSheet> {
  late final _commentCtrl = TextEditingController(text: widget.comment);
  late int _rating = widget.rating;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_rating == 0) {
      MySnackBar.showError(context, l10n.chooseStarsFirst);
      return;
    }
    final result = await ServiceLocator.profiles.reviewSeller(
      sellerId: widget.sellerId,
      rating: _rating,
      comment: _commentCtrl.text,
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(true);
      MySnackBar.showSuccess(context, l10n.reviewPosted);
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HiveSheetHeader(title: l10n.reviewReader(widget.name)),
        Text(
          l10n.reviewReaderHelp,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        InteractiveStarRating(
          currentRating: _rating,
          onRated: (value) => setState(() => _rating = value),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _commentCtrl,
          maxLines: 3,
          decoration: InputDecoration(hintText: l10n.reviewReaderHint),
        ),
        const SizedBox(height: 16),
        MyProgressButton(
          label: l10n.postReview,
          borderRadius: 14,
          onPressedAsync: _save,
        ),
      ],
    );
  }
}
