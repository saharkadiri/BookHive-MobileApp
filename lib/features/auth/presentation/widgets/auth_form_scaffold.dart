import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bookhive_artwork.dart';
import '../../../../core/widgets/progress_button.dart';

void backToLogin(BuildContext context) =>
    context.canPop() ? context.pop() : context.go(AppRoutes.login);

/// The illustrated page shared by every sign-in step.
class AuthPageScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  final VoidCallback onBack;
  final String? safetyCaption;

  const AuthPageScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    required this.onBack,
    this.safetyCaption,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthHeroIllustration(height: 230, onBack: onBack),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: text.headlineLarge
                        ?.copyWith(fontFamily: AppFonts.rounded),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style:
                        text.bodyMedium?.copyWith(color: context.textSecondary),
                  ),
                  const SizedBox(height: 22),
                  ...children,
                  if (safetyCaption != null) ...[
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock_outline_rounded,
                            size: 14, color: context.textSecondary),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(safetyCaption!, style: text.bodySmall),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthFormScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final GlobalKey<FormState> formKey;
  final List<Widget> fields;
  final Widget? belowFields;
  final String submitLabel;
  final bool isLoading;
  final VoidCallback onSubmit;
  final String? footerPrompt;
  final String? footerActionLabel;
  final IconData? footerIcon;
  final VoidCallback? onFooterActionTap;
  final VoidCallback onBack;
  final String? safetyCaption;

  const AuthFormScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.formKey,
    required this.fields,
    this.belowFields,
    required this.submitLabel,
    required this.isLoading,
    required this.onSubmit,
    this.footerPrompt,
    this.footerActionLabel,
    this.footerIcon,
    this.onFooterActionTap,
    required this.onBack,
    this.safetyCaption,
  });

  @override
  Widget build(BuildContext context) {
    return AuthPageScaffold(
      title: title,
      subtitle: subtitle,
      onBack: onBack,
      safetyCaption: safetyCaption,
      children: [
        Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: fields,
          ),
        ),
        if (belowFields != null) ...[
          const SizedBox(height: 10),
          belowFields!,
        ],
        const SizedBox(height: 18),
        MyProgressButton(
          label: submitLabel,
          trailingIcon: Icons.arrow_forward_rounded,
          isLoading: isLoading,
          onPressed: onSubmit,
        ),
        if (footerActionLabel != null && onFooterActionTap != null) ...[
          const SizedBox(height: 10),
          AuthLink(
            prompt: footerPrompt,
            icon: footerIcon,
            label: footerActionLabel!,
            onTap: onFooterActionTap!,
          ),
        ],
      ],
    );
  }
}

/// A centred, underlined link with an optional question before it.
class AuthLink extends StatelessWidget {
  final String? prompt;
  final IconData? icon;
  final String label;
  final VoidCallback onTap;

  const AuthLink({
    super.key,
    this.prompt,
    this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Center(
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.center,
        children: [
          if (prompt != null) Text('$prompt ', style: style),
          if (icon != null) Icon(icon, size: 16, color: context.textPrimary),
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
              child: Text(
                label,
                style: style?.copyWith(
                  color: context.textPrimary,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
