import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bookhive_artwork.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../l10n/app_localizations.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Column(
        children: [
          SizedBox(
            height: screenHeight * 0.48,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AuthHeroIllustration(
                  height: screenHeight * 0.48,
                  showBrandLogo: true,
                ),
                Positioned(
                  top: MediaQuery.of(context).padding.top + 6,
                  right: 12,
                  child: PopupMenuButton<String>(
                    tooltip: l10n.languageLabel,
                    icon: const Icon(Icons.language_rounded),
                    onSelected: (code) =>
                        context.read<LocaleCubit>().setLocale(Locale(code)),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                          value: 'en', child: Text(l10n.languageEnglish)),
                      PopupMenuItem(
                          value: 'fr', child: Text(l10n.languageFrench)),
                      PopupMenuItem(
                          value: 'ar', child: Text(l10n.languageArabic)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      Text(
                        l10n.welcomeEyebrow,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              letterSpacing: 1.2,
                            ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.welcomeTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .headlineLarge
                            ?.copyWith(fontFamily: AppFonts.rounded),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.welcomeSubtitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: context.textSecondary,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Column(
                    children: [
                      HiveButton(
                        label: l10n.createAccount,
                        trailingIcon: Icons.arrow_forward_rounded,
                        onPressed: () => context.push(AppRoutes.signUp),
                      ),
                      const SizedBox(height: 12),
                      HiveButton(
                        label: l10n.logIn,
                        variant: HiveButtonVariant.outlined,
                        onPressed: () => context.push(AppRoutes.login),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
