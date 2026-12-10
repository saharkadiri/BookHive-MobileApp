import 'package:flutter/material.dart';
import '../../../../core/widgets/my_progress_button.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bookhive_artwork.dart';

/// Shared layout Log in and Sign up
class AuthFormScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final GlobalKey<FormState> formKey;
  final List<Widget> fields;
  final Widget? belowFields;
  final String submitLabel;
  final bool isLoading;
  final VoidCallback onSubmit;
  final String footerPrompt;
  final String footerActionLabel;
  final VoidCallback onFooterActionTap;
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
    required this.footerPrompt,
    required this.footerActionLabel,
    required this.onFooterActionTap,
    required this.onBack,
    this.safetyCaption,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthHeroIllustration(height: 195, onBack: onBack),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 32),
              child: Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: context.textSecondary,
                          ),
                    ),
                    const SizedBox(height: 22),
                    ...fields,
                    if (belowFields != null) ...[
                      const SizedBox(height: 10),
                      belowFields!,
                    ],
                    const SizedBox(height: 22),
                    MyProgressButton(
                      label: submitLabel,
                      trailingIcon: Icons.arrow_forward_rounded,
                      isLoading: isLoading,
                      onPressed: onSubmit,
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '$footerPrompt ',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          GestureDetector(
                            onTap: onFooterActionTap,
                            child: Text(
                              footerActionLabel,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: context.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    decoration: TextDecoration.underline,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (safetyCaption != null) ...[
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 14,
                            color: context.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            safetyCaption!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
