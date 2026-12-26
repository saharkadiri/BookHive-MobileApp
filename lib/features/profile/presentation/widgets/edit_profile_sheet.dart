import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/genre_localization.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';

Future<void> showEditProfileSheet(BuildContext context, UserModel user) =>
    showHiveSheet<void>(context, builder: (_) => _EditProfileSheet(user: user));

class _EditProfileSheet extends StatefulWidget {
  final UserModel user;
  const _EditProfileSheet({required this.user});

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl = TextEditingController(text: widget.user.fullName);
  late final _usernameCtrl = TextEditingController(text: widget.user.username);
  late final _bioCtrl = TextEditingController(text: widget.user.bio);
  late final _cityCtrl = TextEditingController(text: widget.user.city);
  late final _phoneCtrl = TextEditingController(text: widget.user.phone);
  late final _genres = {...widget.user.favoriteGenres};

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    _cityCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final result = await addAndWait(
      context.read<AuthBloc>(),
      AuthProfileUpdated(
        widget.user.copyWith(
          fullName: _nameCtrl.text.trim(),
          username: _usernameCtrl.text.trim().toLowerCase(),
          bio: _bioCtrl.text.trim(),
          city: _cityCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          favoriteGenres: _genres.toList(),
        ),
      ),
      resultOf: (state) => state.status.isLoading ? null : state.lastResult,
    );
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop();
      MySnackBar.showSuccess(context, l10n.profileUpdated);
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HiveSheetHeader(title: l10n.editProfile),
          const SizedBox(height: 8),
          HiveTextField(
            label: l10n.fullNameLabel,
            hint: l10n.fullNameHint,
            controller: _nameCtrl,
            validator: (value) =>
                (value?.trim().length ?? 0) < 2 ? l10n.enterYourName : null,
          ),
          const SizedBox(height: 12),
          HiveTextField(
            label: l10n.usernameLabel,
            hint: 'linareads',
            controller: _usernameCtrl,
            validator: (value) =>
                isValidUsername(value) ? null : l10n.usernameRule,
          ),
          const SizedBox(height: 12),
          HiveTextField(
            label: l10n.bioLabel,
            hint: l10n.bioHint,
            controller: _bioCtrl,
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          HiveTextField(
            label: l10n.cityLabel,
            hint: l10n.cityHint,
            controller: _cityCtrl,
          ),
          const SizedBox(height: 12),
          HiveTextField(
            label: l10n.phoneNumberLabel,
            hint: '+213 551 23 45 67',
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            inputFormatters: const [PhoneInputFormatter()],
            validator: (value) => (value?.trim().isEmpty ?? true) ||
                    value!.trim() == widget.user.phone.trim() ||
                    isValidPhone(value)
                ? null
                : l10n.enterValidPhone,
          ),
          const SizedBox(height: 14),
          Text(
            l10n.favoriteGenresLabel,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final genre in AppGenres.bookCategories)
                HiveChip(
                  label: localizedGenre(l10n, genre),
                  isSelected: _genres.contains(genre),
                  onTap: () => setState(
                    () => _genres.contains(genre)
                        ? _genres.remove(genre)
                        : _genres.add(genre),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          MyProgressButton(
            label: l10n.saveProfile,
            borderRadius: 14,
            onPressedAsync: _save,
          ),
        ],
      ),
    );
  }
}
