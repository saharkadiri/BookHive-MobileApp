import 'dart:async';

import '../../../core/config/app_config.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';
import '../../../core/services/media_service.dart';
import '../../../core/services/profile_cache.dart';
import '../../../core/utils/network_errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  static const emailTaken = 'An account with this email already exists.';

  final SupabaseClient _supabase;
  final ProfileCache _cache;

  AuthRepository(this._supabase, [ProfileCache? cache])
      : _cache = cache ?? ProfileCache();

  Future<UserModel?> savedProfile() async {
    final id = _supabase.auth.currentUser?.id;
    return id == null ? null : _cache.read(id);
  }

  Future<({UserModel user, bool isSavedCopy})?> restoreSession() async {
    final authUser = _supabase.auth.currentUser;
    if (authUser == null) return null;
    try {
      return (user: await _loadProfile(authUser), isSavedCopy: false);
    } catch (error) {
      if (!isOfflineError(error)) rethrow;
      final saved = await _cache.read(authUser.id);
      return (
        user: saved ??
            UserModel(
              id: authUser.id,
              fullName: authUser.userMetadata?['full_name'] as String? ?? '',
              username: '',
              email: authUser.email ?? '',
              phone: '',
            ),
        isSavedCopy: true,
      );
    }
  }

  Future<ReturnResult<UserModel>> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.trim().length < 4) {
      return ReturnResult.error(
        'Please enter a valid email and password.',
      );
    }

    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final authUser = response.user;
      if (authUser == null) {
        return ReturnResult.error('Sign in did not return a user.');
      }
      final user = await _loadProfile(authUser);
      return ReturnResult.ok(message: 'Welcome back to BookHive!', data: user);
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<UserModel>> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (fullName.trim().length < 2 || !email.contains('@')) {
      return ReturnResult.error('Please enter valid account details.');
    }

    try {
      final response = await _supabase.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: AppConfig.authRedirectUrl,
        data: {
          'full_name': fullName.trim(),
          if (phone.trim().isNotEmpty) 'phone': phone.trim(),
        },
      );
      final authUser = response.user;
      if (authUser == null) {
        return ReturnResult.error('Account creation did not return a user.');
      }
      if (response.session == null && (authUser.identities?.isEmpty ?? false)) {
        return ReturnResult.error(emailTaken);
      }
      if (response.session == null) {
        return ReturnResult.ok(
          message: 'Check your email to confirm your account, then log in.',
        );
      }
      final user = await _loadProfile(authUser);
      return ReturnResult.ok(message: 'Account created!', data: user);
    } on AuthException catch (error) {
      final isTaken = error.message.toLowerCase().contains('already');
      return ReturnResult.error(isTaken ? emailTaken : errorMessage(error));
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<UserModel>> resendSignupConfirmation({
    required String email,
  }) async {
    if (!email.contains('@')) {
      return ReturnResult.error('Enter a valid email address.');
    }

    try {
      await _supabase.auth.resend(
        type: OtpType.signup,
        email: email.trim(),
        emailRedirectTo: AppConfig.authRedirectUrl,
      );
      return ReturnResult.ok(
        message:
            'A new confirmation email was requested. Check your inbox and spam folder.',
      );
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<UserModel>> updateProfile(UserModel updated) async {
    try {
      final authUser = _supabase.auth.currentUser;
      if (authUser == null || authUser.id != updated.id) {
        return ReturnResult.error('Your session has expired. Log in again.');
      }
      await _supabase
          .from('profiles')
          .update({
            'full_name': updated.fullName.trim(),
            'username': updated.username.trim().toLowerCase(),
            'phone': updated.phone.trim().isEmpty ? null : updated.phone.trim(),
            'bio': updated.bio.trim(),
            'city': updated.city.trim(),
            'favorite_genres': updated.favoriteGenres,
          })
          .eq('id', updated.id)
          .select('id')
          .single();
      final saved = await _loadProfile(authUser);
      return ReturnResult.ok(message: 'Profile updated.', data: saved);
    } on PostgrestException catch (error) {
      return ReturnResult.error(
        error.code == '23505'
            ? 'This username is already taken.'
            : error.message,
      );
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<UserModel>> uploadAvatar(PickedPhoto photo) async {
    final authUser = _supabase.auth.currentUser;
    if (authUser == null) {
      return ReturnResult.error('Sign in to add a profile image.');
    }

    final path = '${authUser.id}/avatar.${photo.extension}';
    try {
      await _supabase.storage.from('profile-avatars').uploadBinary(
            path,
            photo.bytes,
            fileOptions: FileOptions(
              contentType: photo.contentType,
              upsert: true,
            ),
          );
      final publicUrl =
          _supabase.storage.from('profile-avatars').getPublicUrl(path);
      final avatarUrl = '$publicUrl?t=${DateTime.now().millisecondsSinceEpoch}';
      await _supabase
          .from('profiles')
          .update({'avatar_url': avatarUrl})
          .eq('id', authUser.id)
          .select('id')
          .single();
      final saved = await _loadProfile(authUser);
      return ReturnResult.ok(message: 'Profile image uploaded.', data: saved);
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<void>> sendPasswordReset({required String email}) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: AppConfig.authRedirectUrl,
      );
      return ReturnResult.ok(message: 'Email sent.');
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<ReturnResult<UserModel>> setNewPassword(String password) async {
    try {
      final response = await _supabase.auth.updateUser(
        UserAttributes(password: password),
      );
      return ReturnResult.ok(
        message: 'Password changed.',
        data: await _loadProfile(response.user!),
      );
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<void> forgetProfile() => _cache.clear();

  Future<ReturnResult<void>> logout() async {
    try {
      await forgetProfile();
      await _supabase.auth.signOut(scope: SignOutScope.local);
      return ReturnResult.ok(message: 'Signed out from BookHive.');
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
    }
  }

  Future<UserModel> _loadProfile(User authUser) async {
    final profile = await _supabase
        .from('profiles')
        .select()
        .eq('id', authUser.id)
        .maybeSingle();
    if (profile == null) {
      throw const AuthException(
        'Your profile is still being created. Please try again.',
      );
    }
    final public = await _supabase
        .from('public_profiles')
        .select()
        .eq('id', authUser.id)
        .maybeSingle();
    final stats = UserModel.fromPublicRow({...?public, ...profile});
    final user = stats.copyWith(
      email: authUser.email ?? '',
      phone: profile['phone'] as String? ?? '',
    );
    if (_supabase.auth.currentUser?.id == user.id) {
      unawaited(_cache.save(user));
    }
    return user;
  }
}
