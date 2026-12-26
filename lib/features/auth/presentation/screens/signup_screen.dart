import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/auth_repository.dart';
import '../../logic/auth_bloc.dart';
import '../widgets/auth_form_scaffold.dart';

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
  String? _takenEmail;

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
        if (state.status.isFailure &&
            state.errorMessage == AuthRepository.emailTaken) {
          setState(() => _takenEmail = _emailCtrl.text.trim());
        } else if (state.status.isFailure && state.errorMessage != null) {
          MySnackBar.showError(context, state.errorMessage!);
        } else if (state.isAuthenticated) {
          context.go(AppRoutes.packagesWelcome);
        } else if (state.status.isSuccess &&
            state.lastResult?.success == true) {
          MySnackBar.showInfo(context, l10n.confirmationEmailSent);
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
          onBack: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.welcome),
          footerPrompt: l10n.alreadyInHive,
          footerActionLabel: l10n.logIn,
          onFooterActionTap: () => context.pushReplacement(AppRoutes.login),
          fields: [
            HiveTextField(
              label: l10n.fullNameLabel,
              hint: l10n.fullNameHint,
              controller: _nameCtrl,
              suffixIcon: Icons.person_outline_rounded,
              validator: (v) => (v == null || v.trim().length < 2)
                  ? l10n.enterYourName
                  : null,
            ),
            const SizedBox(height: 14),
            HiveTextField(
              label: l10n.emailLabel,
              hint: 'you@example.com',
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => setState(() => _takenEmail = null),
              suffixIcon: Icons.mail_outline_rounded,
              validator: (v) => isValidEmail(v) ? null : l10n.enterValidEmail,
            ),
            const SizedBox(height: 14),
            HiveTextField(
              label: l10n.phoneOptionalLabel,
              hint: '+213 551 23 45 67',
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              inputFormatters: const [PhoneInputFormatter()],
              suffixIcon: Icons.phone_outlined,
              validator: (v) => (v?.trim().isEmpty ?? true) || isValidPhone(v)
                  ? null
                  : l10n.enterValidPhone,
            ),
            const SizedBox(height: 14),
            HiveTextField(
              label: l10n.passwordLabel,
              hint: l10n.createPasswordHint,
              helperText: l10n.passwordRule,
              controller: _passwordCtrl,
              isPassword: true,
              validator: (v) => isStrongPassword(v) ? null : l10n.passwordRule,
            ),
            const SizedBox(height: 14),
            HiveTextField(
              label: l10n.confirmPasswordLabel,
              hint: l10n.confirmPasswordHint,
              controller: _confirmCtrl,
              isPassword: true,
              validator: (v) =>
                  v != _passwordCtrl.text ? l10n.passwordsDoNotMatch : null,
            ),
          ],
          belowFields: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_takenEmail case final email?)
                _EmailTakenCard(email: email)
              else if (state.status.isSuccess &&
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
                const _LegalNotice(),
            ],
          ),
        );
      },
    );
  }
}

class _EmailTakenCard extends StatelessWidget {
  final String email;
  const _EmailTakenCard({required this.email});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String route(String path) =>
        Uri(path: path, queryParameters: {'email': email}).toString();
    return HiveCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.accountAlreadyExists,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 12),
          HiveButton(
            label: l10n.logIn,
            height: 46,
            borderRadius: 14,
            onPressed: () => context.pushReplacement(route(AppRoutes.login)),
          ),
          const SizedBox(height: 8),
          HiveButton(
            label: l10n.resetPasswordAction,
            variant: HiveButtonVariant.outlined,
            height: 46,
            borderRadius: 14,
            onPressed: () => context.push(route(AppRoutes.forgotPassword)),
          ),
        ],
      ),
    );
  }
}

class _LegalNotice extends StatelessWidget {
  const _LegalNotice();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodySmall;
    Widget link(String label, String route) => InkWell(
          onTap: () => context.push(route),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              label,
              style: style?.copyWith(
                color: context.textPrimary,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        );
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('${l10n.legalNotice} ', style: style),
        link(l10n.termsOfService, AppRoutes.terms),
        Text(' ${l10n.andWord} ', style: style),
        link(l10n.privacyPolicy, AppRoutes.privacy),
      ],
    );
  }
}
