import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/auth_bloc.dart';
import '../widgets/auth_form_scaffold.dart';

/// Log in
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController(text: 'lina.noui@bookhive.dz');
  final _passwordCtrl = TextEditingController(text: 'bookhive123');

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      context.read<AuthBloc>().add(
            AuthLoginSubmitted(
              email: _emailCtrl.text,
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
        }
      },
      builder: (context, state) {
        return AuthFormScaffold(
          title: l10n.loginTitle,
          subtitle: l10n.loginSubtitle,
          formKey: _formKey,
          isLoading: state.status.isLoading,
          submitLabel: l10n.logIn,
          onSubmit: _submit,
          onBack: () => context.pop(),
          footerPrompt: 'New to BookHive?',
          footerActionLabel: l10n.createAccount,
          onFooterActionTap: () => context.pushReplacement(AppRoutes.signUp),
          safetyCaption: l10n.safePlaceFooter,
          fields: [
            HiveTextField(
              label: 'Email or username',
              hint: 'you@example.com',
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              suffixIcon: Icons.mail_outline_rounded,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Please enter your email or username';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            HiveTextField(
              label: 'Password',
              hint: 'Enter your password',
              controller: _passwordCtrl,
              isPassword: true,
              validator: (v) {
                if (v == null || v.length < 4) {
                  return 'Password must be at least 4 characters';
                }
                return null;
              },
            ),
          ],
          belowFields: Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () {
                MySnackBar.showInfo(
                  context,
                  'Password recovery is scheduled post-MVP.',
                );
              },
              child: Text(
                'Forgot password?',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textPrimary,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
              ),
            ),
          ),
        );
      },
    );
  }
}
