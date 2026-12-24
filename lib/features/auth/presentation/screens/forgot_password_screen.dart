import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/service_locator.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../widgets/auth_form_scaffold.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _emailCtrl = TextEditingController(text: widget.initialEmail);
  bool _isSending = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final email = _emailCtrl.text.trim();
    setState(() => _isSending = true);
    final result = await ServiceLocator.auth.sendPasswordReset(email: email);
    if (!mounted) return;
    setState(() => _isSending = false);
    if (result.success) {
      context.pushReplacement(AppRoutes.emailSent, extra: email);
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthFormScaffold(
      title: l10n.forgotPassword,
      subtitle: l10n.forgotPasswordSubtitle,
      formKey: _formKey,
      isLoading: _isSending,
      submitLabel: l10n.sendVerificationLink,
      onSubmit: _submit,
      onBack: () => backToLogin(context),
      footerActionLabel: l10n.backToLogin,
      footerIcon: Icons.arrow_back_rounded,
      onFooterActionTap: () => backToLogin(context),
      safetyCaption: l10n.safePlaceFooter,
      fields: [
        HiveTextField(
          label: l10n.emailLabel,
          hint: 'you@example.com',
          helperText: l10n.forgotPasswordHelp,
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          suffixIcon: Icons.mail_outline_rounded,
          validator: (value) =>
              isValidEmail(value) ? null : l10n.enterValidEmail,
        ),
      ],
    );
  }
}
