import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/service_locator.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../widgets/auth_form_scaffold.dart';

class EmailSentScreen extends StatefulWidget {
  final String email;
  const EmailSentScreen({super.key, required this.email});

  @override
  State<EmailSentScreen> createState() => _EmailSentScreenState();
}

class _EmailSentScreenState extends State<EmailSentScreen> {
  bool _isSending = false;

  Future<void> _openEmailApp() async {
    final l10n = AppLocalizations.of(context);
    // iOS can open the inbox; elsewhere the email app opens on a new message.
    final uri = Uri(
      scheme:
          defaultTargetPlatform == TargetPlatform.iOS ? 'message' : 'mailto',
    );
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      opened = false;
    }
    if (!opened && mounted) MySnackBar.showInfo(context, l10n.noEmailApp);
  }

  Future<void> _resend() async {
    if (_isSending) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _isSending = true);
    final result =
        await ServiceLocator.auth.sendPasswordReset(email: widget.email);
    if (!mounted) return;
    setState(() => _isSending = false);
    if (result.success) {
      MySnackBar.showSuccess(context, l10n.emailResent);
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return AuthPageScaffold(
      title: l10n.emailSentTitle,
      subtitle: l10n.emailSentSubtitle,
      onBack: () => backToLogin(context),
      safetyCaption: l10n.safePlaceFooter,
      children: [
        HiveCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.mark_email_read_outlined, color: context.textPrimary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.verificationSentTo, style: text.bodySmall),
                    const SizedBox(height: 2),
                    Text(widget.email, style: text.titleMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        HiveButton(
          label: l10n.openEmailApp,
          trailingIcon: Icons.open_in_new_rounded,
          onPressed: _openEmailApp,
        ),
        const SizedBox(height: 14),
        AuthLink(
          prompt: l10n.didNotGetEmail,
          label: _isSending ? l10n.sending : l10n.resendLink,
          onTap: _resend,
        ),
        Center(
          child: Text(
            l10n.checkSpam,
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
        ),
        AuthLink(
          label: l10n.changeEmail,
          onTap: () => context.pushReplacement(
            Uri(
              path: AppRoutes.forgotPassword,
              queryParameters: {'email': widget.email},
            ).toString(),
          ),
        ),
        AuthLink(
          icon: Icons.arrow_back_rounded,
          label: l10n.backToLogin,
          onTap: () => backToLogin(context),
        ),
      ],
    );
  }
}
