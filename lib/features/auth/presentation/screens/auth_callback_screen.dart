import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import '../../../../core/bloc/async_status.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/auth_bloc.dart';

class AuthCallbackScreen extends StatefulWidget {
  final String? errorMessage;

  const AuthCallbackScreen({super.key, this.errorMessage});

  @override
  State<AuthCallbackScreen> createState() => _AuthCallbackScreenState();
}

class _AuthCallbackScreenState extends State<AuthCallbackScreen> {
  StreamSubscription<supabase.AuthState>? _authSubscription;
  Timer? _timeout;
  String? _message;
  bool _checkingSession = false;

  @override
  void initState() {
    super.initState();
    _message = widget.errorMessage;
    if (_message != null) return;

    _authSubscription =
        supabase.Supabase.instance.client.auth.onAuthStateChange.listen(
      (data) {
        // app.dart opens the new-password page for a recovery link.
        if (data.event == supabase.AuthChangeEvent.passwordRecovery) {
          _timeout?.cancel();
          return;
        }
        if (data.session != null) _checkSession();
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() => _message = error.toString());
        _timeout?.cancel();
      },
    );

    _timeout = Timer(const Duration(seconds: 12), () {
      if (mounted) {
        setState(() {
          _message = AppLocalizations.of(context).confirmationMaybeDone;
        });
      }
    });
  }

  void _checkSession() {
    if (!mounted || _checkingSession) return;
    _checkingSession = true;
    _timeout?.cancel();
    context.read<AuthBloc>().add(const AuthCheckRequested());
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state.status.isSuccess && state.isAuthenticated) {
          context.go(AppRoutes.home);
        } else if (state.status.isFailure) {
          setState(() => _message = state.errorMessage);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_message == null) ...[
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(AppLocalizations.of(context).finishingConfirmation),
                  ] else ...[
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.go(AppRoutes.login),
                      child: Text(AppLocalizations.of(context).continueToLogin),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
