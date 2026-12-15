import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/models/book_model.dart';
import '../../../../core/models/post_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/my_progress_button.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../logic/community_bloc.dart';
import '../../../../l10n/app_localizations.dart';

/// Shared sheet for Add Post
Future<void> showAddPostBottomSheet(
  BuildContext context, {
  PostModel? existingPost,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _PostComposerSheetBody(existingPost: existingPost),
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
  BookModel? _taggedBook;
  Uint8List? _photoBytes;
  String? _photoExtension;
  String? _photoContentType;
  bool _removePhoto = false;
  late bool _isSpoiler;

  bool get _isEditing => widget.existingPost != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existingPost;
    _textCtrl = TextEditingController(text: p?.text ?? '');
    _isSpoiler = p?.isSpoiler ?? false;
    if (p?.taggedBookId != null) {
      _taggedBook =
          context.read<BookCatalogBloc>().state.findById(p!.taggedBookId!);
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (image == null) return;

      final extension = image.name.split('.').last.toLowerCase();
      final contentType = switch (extension) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => null,
      };
      if (contentType == null) {
        if (mounted) {
          MySnackBar.showError(context, 'Choose a JPG, PNG, or WebP image.');
        }
        return;
      }

      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoExtension = extension == 'jpeg' ? 'jpg' : extension;
        _photoContentType = contentType;
        _removePhoto = false;
      });
    } on Exception catch (error) {
      if (mounted) MySnackBar.showError(context, error.toString());
    }
  }

  Future<void> _submit() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) {
      MySnackBar.showError(context, 'Please write something first.');
      return;
    }

    final communityBloc = context.read<CommunityBloc>();
    final previousResult = communityBloc.state.lastResult;
    if (_isEditing) {
      communityBloc.add(
        CommunityPostEdited(
          postId: widget.existingPost!.id,
          text: text,
          taggedBookId: _taggedBook?.id,
          taggedBookTitle: _taggedBook?.title,
          photoBytes: _photoBytes,
          photoExtension: _photoExtension,
          photoContentType: _photoContentType,
          removePhoto: _removePhoto,
          isSpoiler: _isSpoiler,
        ),
      );
    } else {
      final user = context.read<AuthBloc>().state.user;
      if (user == null) {
        MySnackBar.showError(context, 'Sign in to publish a post.');
        return;
      }
      communityBloc.add(
        CommunityPostCreated(
          author: user,
          text: text,
          taggedBookId: _taggedBook?.id,
          taggedBookTitle: _taggedBook?.title,
          photoBytes: _photoBytes,
          photoExtension: _photoExtension,
          photoContentType: _photoContentType,
          isSpoiler: _isSpoiler,
        ),
      );
    }

    final resultState = await communityBloc.stream.firstWhere(
      (state) =>
          !state.status.isLoading &&
          state.lastResult != null &&
          !identical(state.lastResult, previousResult),
    );
    if (!mounted) return;
    if (resultState.lastResult?.success == true) {
      Navigator.of(context).pop();
      MySnackBar.showSuccess(context, resultState.lastResult!.message);
    } else {
      MySnackBar.showError(
        context,
        resultState.lastResult?.message ?? 'Could not save your post.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = context.watch<AuthBloc>().state.user;
    final books = context.watch<BookCatalogBloc>().state.books;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isEditing) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l10n.editPost,
                      style: Theme.of(context).textTheme.titleLarge),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: AppColors.honeyDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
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
                            ? '${user?.fullName ?? ''} · You'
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
                if (!_isEditing)
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: AppColors.honeyDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: context.surfaceAltColor,
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickPhoto,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(
                _photoBytes != null ||
                        (!_removePhoto && widget.existingPost?.photoUrl != null)
                    ? 'Change picture'
                    : 'Add a picture',
              ),
            ),
            if (_photoBytes != null ||
                (!_removePhoto && widget.existingPost?.photoUrl != null))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: _photoBytes != null
                          ? Image.memory(
                              _photoBytes!,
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
                        _photoBytes = null;
                        _removePhoto = true;
                      }),
                      child: const Text('Remove picture'),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            DropdownButtonFormField<BookModel?>(
              initialValue: _taggedBook,
              isExpanded: true,
              decoration: InputDecoration(
                hintText: l10n.tagBookOptional,
                prefixIcon: Icon(Icons.menu_book_outlined, size: 19),
              ),
              items: [
                DropdownMenuItem<BookModel?>(
                  value: null,
                  child:
                      Text(l10n.noBookTagged, overflow: TextOverflow.ellipsis),
                ),
                ...books.map(
                  (b) => DropdownMenuItem<BookModel?>(
                    value: b,
                    child: Text(b.title, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (val) => setState(() => _taggedBook = val),
            ),
            if (AppConfig.enableSpoilerBlurInPosts) ...[
              const SizedBox(height: 6),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  l10n.postBlurSpoiler,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                subtitle: Text(
                  l10n.postSpoilerHelp,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                activeThumbColor: AppColors.honey,
                value: _isSpoiler,
                onChanged: (v) => setState(() => _isSpoiler = v),
              ),
            ],
            const SizedBox(height: 12),
            MyProgressButton(
              label: _isEditing ? l10n.postSaveChanges : l10n.postSubmit,
              borderRadius: 14,
              onPressedAsync: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
