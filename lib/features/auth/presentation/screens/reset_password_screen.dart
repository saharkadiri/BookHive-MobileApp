import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/service_locator.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/auth_bloc.dart';
import '../widgets/auth_form_scaffold.dart';

/// Opened by the link in the password email.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _isSaving = true);
    final result = await ServiceLocator.auth.setNewPassword(_passwordCtrl.text);
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (!result.success) {
      MySnackBar.showError(context, result.message);
      return;
    }
    MySnackBar.showSuccess(context, l10n.passwordChanged);
    context.read<AuthBloc>().add(const AuthCheckRequested());
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthFormScaffold(
      title: l10n.newPasswordTitle,
      subtitle: l10n.newPasswordSubtitle,
      formKey: _formKey,
      isLoading: _isSaving,
      submitLabel: l10n.saveNewPassword,
      onSubmit: _submit,
      onBack: () => backToLogin(context),
      safetyCaption: l10n.safePlaceFooter,
      fields: [
        HiveTextField(
          label: l10n.newPasswordLabel,
          hint: l10n.createPasswordHint,
          helperText: l10n.passwordRule,
          controller: _passwordCtrl,
          isPassword: true,
          validator: (value) =>
              isStrongPassword(value) ? null : l10n.passwordRule,
        ),
        const SizedBox(height: 14),
        HiveTextField(
          label: l10n.confirmPasswordLabel,
          hint: l10n.confirmPasswordHint,
          controller: _confirmCtrl,
          isPassword: true,
          validator: (value) =>
              value == _passwordCtrl.text ? null : l10n.passwordsDoNotMatch,
        ),
      ],
    );
  }
}
