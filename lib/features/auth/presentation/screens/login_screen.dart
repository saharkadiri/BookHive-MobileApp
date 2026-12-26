import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/auth_bloc.dart';
import '../widgets/auth_form_scaffold.dart';

class LoginScreen extends StatefulWidget {
  final String initialEmail;
  const LoginScreen({super.key, this.initialEmail = ''});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _emailCtrl = TextEditingController(text: widget.initialEmail);
  final _passwordCtrl = TextEditingController();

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
          onBack: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.welcome),
          footerPrompt: l10n.newToBookHive,
          footerActionLabel: l10n.createAccount,
          onFooterActionTap: () => context.pushReplacement(AppRoutes.signUp),
          safetyCaption: l10n.safePlaceFooter,
          fields: [
            HiveTextField(
              label: l10n.emailLabel,
              hint: 'you@example.com',
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              suffixIcon: Icons.mail_outline_rounded,
              validator: (v) => isValidEmail(v) ? null : l10n.enterValidEmail,
            ),
            const SizedBox(height: 16),
            HiveTextField(
              label: l10n.passwordLabel,
              hint: l10n.enterPasswordHint,
              controller: _passwordCtrl,
              isPassword: true,
              validator: (v) =>
                  (v == null || v.isEmpty) ? l10n.enterPasswordHint : null,
            ),
          ],
          belowFields: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: InkWell(
              onTap: () => context.push(
                Uri(
                  path: AppRoutes.forgotPassword,
                  queryParameters: {'email': _emailCtrl.text.trim()},
                ).toString(),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.forgotPassword,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textPrimary,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
