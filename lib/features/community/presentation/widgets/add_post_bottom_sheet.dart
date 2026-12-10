import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  late bool _hasPhoto;
  late bool _isSpoiler;

  bool get _isEditing => widget.existingPost != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existingPost;
    _textCtrl = TextEditingController(text: p?.text ?? '');
    _hasPhoto = p?.hasPhotoPlaceholder ?? false;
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

  Future<void> _submit() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) {
      MySnackBar.showError(context, 'Please write something first.');
      return;
    }

    if (_isEditing) {
      context.read<CommunityBloc>().add(
            CommunityPostEdited(
              postId: widget.existingPost!.id,
              text: text,
              taggedBookId: _taggedBook?.id,
              taggedBookTitle: _taggedBook?.title,
              hasPhoto: _hasPhoto,
              isSpoiler: _isSpoiler,
            ),
          );
      Navigator.of(context).pop();
      MySnackBar.showSuccess(context, 'Post updated!');
      return;
    }

    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;

    context.read<CommunityBloc>().add(
          CommunityPostCreated(
            author: user,
            text: text,
            taggedBookId: _taggedBook?.id,
            taggedBookTitle: _taggedBook?.title,
            hasPhoto: _hasPhoto,
            isSpoiler: _isSpoiler,
          ),
        );
    Navigator.of(context).pop();
    MySnackBar.showSuccess(context, 'Posted to the hive!');
  }

  @override
  Widget build(BuildContext context) {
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
                  Text('Edit post',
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
                HexAvatar(initials: user?.initials ?? 'LN', size: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isEditing
                            ? '${user?.fullName ?? 'Lina Noui'} · You'
                            : (user?.fullName ?? 'Lina Noui'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'Sharing with the hive',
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
                decoration: const InputDecoration(
                  hintText: "What's on your mind?",
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () => setState(() => _hasPhoto = !_hasPhoto),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: _hasPhoto ? AppColors.honeySoft : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.honeyDark.withAlpha(150),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _hasPhoto
                          ? Icons.check_circle_rounded
                          : Icons.add_photo_alternate_outlined,
                      size: 20,
                      color: AppColors.honeyDark,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _hasPhoto ? 'Picture attached' : 'Add a picture',
                      style: const TextStyle(
                        color: AppColors.honeyDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<BookModel?>(
              initialValue: _taggedBook,
              decoration: const InputDecoration(
                hintText: 'Tag a book (optional)',
                prefixIcon: Icon(Icons.menu_book_outlined, size: 19),
              ),
              items: [
                const DropdownMenuItem<BookModel?>(
                  value: null,
                  child: Text('No book tagged'),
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
                  'Blur as spoiler',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                subtitle: Text(
                  'Keep the hive spoiler-free — readers tap to reveal.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                activeColor: AppColors.honey,
                value: _isSpoiler,
                onChanged: (v) => setState(() => _isSpoiler = v),
              ),
            ],
            const SizedBox(height: 12),
            MyProgressButton(
              label: _isEditing ? 'Save changes' : 'Post to the hive',
              borderRadius: 14,
              onPressedAsync: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
