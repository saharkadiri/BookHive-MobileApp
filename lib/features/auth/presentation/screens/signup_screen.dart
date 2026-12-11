import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/auth_bloc.dart';
import '../widgets/auth_form_scaffold.dart';

/// Sign up
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      context.read<AuthBloc>().add(
            AuthSignUpSubmitted(
              fullName: _nameCtrl.text,
              email: _emailCtrl.text,
              phone: _phoneCtrl.text,
              password: _passwordCtrl.text,
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state.status.isFailure && state.errorMessage != null) {
          MySnackBar.showError(context, state.errorMessage!);
        } else if (state.isAuthenticated) {
          context.go(AppRoutes.home);
        } else if (state.status.isSuccess &&
            state.lastResult?.success == true) {
          MySnackBar.showInfo(context, state.lastResult!.message);
        }
      },
      builder: (context, state) {
        return AuthFormScaffold(
          title: l10n.signupTitle,
          subtitle: l10n.signupSubtitle,
          formKey: _formKey,
          isLoading: state.status.isLoading,
          submitLabel: l10n.createAccount,
          onSubmit: _submit,
          onBack: () => context.pop(),
          footerPrompt: 'Already part of the hive?',
          footerActionLabel: l10n.logIn,
          onFooterActionTap: () => context.pushReplacement(AppRoutes.login),
          fields: [
            HiveTextField(
              label: 'Full name',
              hint: 'Your full name',
              controller: _nameCtrl,
              suffixIcon: Icons.person_outline_rounded,
              validator: (v) =>
                  (v == null || v.trim().length < 2) ? 'Enter your name' : null,
            ),
            const SizedBox(height: 14),
            HiveTextField(
              label: 'Email',
              hint: 'you@example.com',
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              suffixIcon: Icons.mail_outline_rounded,
              validator: (v) => (v == null || !v.contains('@'))
                  ? 'Enter a valid email address'
                  : null,
            ),
            const SizedBox(height: 14),
            HiveTextField(
              label: 'Phone number (optional for sellers)',
              hint: '+213 551 23 45 67',
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              suffixIcon: Icons.phone_outlined,
            ),
            const SizedBox(height: 14),
            HiveTextField(
              label: 'Password',
              hint: 'Create a password',
              helperText: 'Use at least 8 characters.',
              controller: _passwordCtrl,
              isPassword: true,
              validator: (v) => (v == null || v.length < 8)
                  ? 'Use at least 8 characters'
                  : null,
            ),
            const SizedBox(height: 14),
            HiveTextField(
              label: 'Confirm password',
              hint: 'Re-enter your password',
              controller: _confirmCtrl,
              isPassword: true,
              validator: (v) =>
                  v != _passwordCtrl.text ? 'Passwords do not match' : null,
            ),
          ],
          belowFields: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (state.status.isSuccess &&
                  state.lastResult?.success == true &&
                  state.user == null) ...[
                Text(
                  l10n.confirmationEmailSent,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                TextButton(
                  onPressed: state.status.isLoading
                      ? null
                      : () => context.read<AuthBloc>().add(
                            AuthResendConfirmationRequested(
                              email: _emailCtrl.text,
                            ),
                          ),
                  child: Text(l10n.resendConfirmationEmail),
                ),
              ] else
                Text(
                  'By creating an account, you agree to our Terms of service and Privacy policy.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        );
      },
    );
  }
}
