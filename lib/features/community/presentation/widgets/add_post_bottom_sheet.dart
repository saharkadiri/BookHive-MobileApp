import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/models/post_model.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/utils/spoiler_markup.dart';
import '../../../../core/services/media_service.dart';
import '../../../../core/widgets/book_picker_sheet.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/photo_picker.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../logic/community_bloc.dart';
import '../../../../l10n/app_localizations.dart';

Future<void> showAddPostBottomSheet(
  BuildContext context, {
  PostModel? existingPost,
}) {
  return showHiveSheet<void>(
    context,
    builder: (_) => _PostComposerSheetBody(existingPost: existingPost),
  );
}

class _PostComposerSheetBody extends StatefulWidget {
  final PostModel? existingPost;
  const _PostComposerSheetBody({this.existingPost});

  @override
  State<_PostComposerSheetBody> createState() => _PostComposerSheetBodyState();
}

class _PostComposerSheetBodyState extends State<_PostComposerSheetBody> {
  late final TextEditingController _textCtrl;
  PickedPhoto? _photo;
  String? _taggedBookId;
  String? _taggedBookTitle;
  bool _removePhoto = false;

  bool get _isEditing => widget.existingPost != null;

  @override
  void initState() {
    super.initState();
    _textCtrl = TextEditingController(text: widget.existingPost?.text ?? '');
    _taggedBookId = widget.existingPost?.taggedBookId;
    _taggedBookTitle = widget.existingPost?.taggedBookTitle;
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final photo = await pickPhotoOrExplain(context);
    if (photo == null || !mounted) return;
    setState(() {
      _photo = photo;
      _removePhoto = false;
    });
  }

  Future<void> _pickBook() async {
    final l10n = AppLocalizations.of(context);
    final book = await showBookPicker(context, title: l10n.tagBook);
    if (book == null || !mounted) return;
    setState(() {
      _taggedBookId = book.id;
      _taggedBookTitle = book.title;
    });
  }

  void _toggleSpoiler() {
    final l10n = AppLocalizations.of(context);
    final selection = _textCtrl.selection;
    if (!selection.isValid || selection.isCollapsed) {
      MySnackBar.showInfo(context, l10n.selectTextToBlur);
      return;
    }
    final next = toggleSpoiler(_textCtrl.text, selection.start, selection.end);
    _textCtrl.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final text = _textCtrl.text.trim();
    if (text.isEmpty) {
      MySnackBar.showError(context, l10n.writeSomethingFirst);
      return;
    }
    final existing = widget.existingPost;
    final result = await addAndWait(
      context.read<CommunityBloc>(),
      existing == null
          ? CommunityPostCreated(
              text: text,
              taggedBookId: _taggedBookId,
              photo: _photo,
            )
          : CommunityPostEdited(
              post: existing,
              text: text,
              taggedBookId: _taggedBookId,
              removeBookTag: _taggedBookId == null,
              photo: _photo,
              removePhoto: _removePhoto,
            ),
      resultOf: (state) => state.lastResult,
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop();
      MySnackBar.showSuccess(
        context,
        existing == null ? l10n.postPublished : l10n.postUpdated,
      );
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = context.watch<AuthBloc>().state.user;
    final cancelButton = TextButton(
      onPressed: () => Navigator.of(context).pop(),
      child: Text(
        l10n.cancel,
        style: TextStyle(
          color: context.accentText,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isEditing) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.editPost,
                  style: Theme.of(context).textTheme.titleLarge),
              cancelButton,
            ],
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            HexAvatar(initials: user?.initials ?? 'BH', size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isEditing
                        ? '${user?.fullName ?? ''} · ${l10n.youLabel}'
                        : (user?.fullName ?? ''),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    l10n.postSharingHive,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            if (!_isEditing) cancelButton,
          ],
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: context.surfaceAltColor,
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Semantics(
            label: l10n.postWhatsMind,
            child: TextField(
              controller: _textCtrl,
              maxLines: 5,
              autofocus: true,
              decoration: InputDecoration(
                hintText: l10n.postWhatsMind,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _pickBook,
          icon: const Icon(Icons.menu_book_outlined),
          label: Text(_taggedBookTitle ?? l10n.tagBook),
        ),
        if (_taggedBookId != null)
          TextButton(
            onPressed: () => setState(() {
              _taggedBookId = null;
              _taggedBookTitle = null;
            }),
            child: Text(l10n.removeBookTag),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _pickPhoto,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(
            _photo != null ||
                    (!_removePhoto && widget.existingPost?.photoUrl != null)
                ? l10n.changePicture
                : l10n.addPicture,
          ),
        ),
        if (_photo != null ||
            (!_removePhoto && widget.existingPost?.photoUrl != null))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _photo != null
                      ? Image.memory(
                          _photo!.bytes,
                          width: 88,
                          height: 72,
                          fit: BoxFit.cover,
                        )
                      : Image.network(
                          widget.existingPost!.photoUrl!,
                          width: 88,
                          height: 72,
                          fit: BoxFit.cover,
                        ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => setState(() {
                    _photo = null;
                    _removePhoto = true;
                  }),
                  child: Text(l10n.removePicture),
                ),
              ],
            ),
          ),
        if (AppConfig.enableSpoilerBlurInPosts) ...[
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: _toggleSpoiler,
            icon: const Icon(Icons.blur_on_rounded),
            label: Text(l10n.blurSelectedText),
          ),
        ],
        const SizedBox(height: 12),
        MyProgressButton(
          label: _isEditing ? l10n.postSaveChanges : l10n.postSubmit,
          borderRadius: 14,
          onPressedAsync: _submit,
        ),
      ],
    );
  }
}
