import 'dart:typed_data';

import '../../../core/config/app_config.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  final SupabaseClient _supabase;

  AuthRepository(this._supabase);

  Future<UserModel?> restoreSession() async {
    final authUser = _supabase.auth.currentUser;
    if (authUser == null) return null;
    return _loadProfile(authUser);
  }

  Future<ReturnResult<UserModel>> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.trim().length < 4) {
      return const ReturnResult.error(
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
        return const ReturnResult.error('Sign in did not return a user.');
      }
      final user = await _loadProfile(authUser);
      return ReturnResult.ok(message: 'Welcome back to BookHive!', data: user);
    } on AuthException catch (error) {
      return ReturnResult.error(error.message);
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      return ReturnResult.error(error.toString());
    }
  }

  Future<ReturnResult<UserModel>> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (fullName.trim().length < 2 || !email.contains('@')) {
      return const ReturnResult.error('Please enter valid account details.');
    }

    try {
      final response = await _supabase.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: AppConfig.authRedirectUrl,
        data: {
          'full_name': fullName.trim(),
          'username': fullName.trim(),
        },
      );
      final authUser = response.user;
      if (authUser == null) {
        return const ReturnResult.error(
            'Account creation did not return a user.');
      }
      if (response.session == null) {
        return const ReturnResult.ok(
          message: 'Check your email to confirm your account, then log in.',
        );
      }
      await _supabase.from('profiles').update({
        'username': fullName.trim(),
        'phone': phone.trim().isEmpty ? null : phone.trim(),
      }).eq('id', authUser.id);
      final user = await _loadProfile(authUser);
      return ReturnResult.ok(message: 'Account created!', data: user);
    } on AuthException catch (error) {
      return ReturnResult.error(error.message);
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      return ReturnResult.error(error.toString());
    }
  }

  Future<ReturnResult<UserModel>> resendSignupConfirmation({
    required String email,
  }) async {
    if (!email.contains('@')) {
      return const ReturnResult.error('Enter a valid email address.');
    }

    try {
      await _supabase.auth.resend(
        type: OtpType.signup,
        email: email.trim(),
        emailRedirectTo: AppConfig.authRedirectUrl,
      );
      return const ReturnResult.ok(
        message:
            'A new confirmation email was requested. Check your inbox and spam folder.',
      );
    } on AuthException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      return ReturnResult.error(error.toString());
    }
  }

  Future<ReturnResult<UserModel>> updateProfile(UserModel updated) async {
    try {
      final authUser = _supabase.auth.currentUser;
      if (authUser == null || authUser.id != updated.id) {
        return const ReturnResult.error(
            'Your session has expired. Log in again.');
      }
      await _supabase
          .from('profiles')
          .update({
            'full_name': updated.fullName.trim(),
            'username': updated.fullName.trim(),
            'phone': updated.phone.trim().isEmpty ? null : updated.phone.trim(),
            'bio': updated.bio.trim(),
            'city': updated.city.trim(),
          })
          .eq('id', updated.id)
          .select('id')
          .single();
      final saved = await _loadProfile(authUser);
      return ReturnResult.ok(message: 'Profile updated.', data: saved);
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on AuthException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      return ReturnResult.error(error.toString());
    }
  }

  Future<ReturnResult<UserModel>> uploadAvatar({
    required Uint8List bytes,
    required String extension,
    required String contentType,
  }) async {
    final authUser = _supabase.auth.currentUser;
    if (authUser == null) {
      return const ReturnResult.error('Sign in to add a profile image.');
    }

    final path = '${authUser.id}/avatar.$extension';
    try {
      await _supabase.storage.from('profile-avatars').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: contentType,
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
    } on StorageException catch (error) {
      return ReturnResult.error(error.message);
    } on PostgrestException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      return ReturnResult.error(error.toString());
    }
  }

  Future<ReturnResult<void>> logout() async {
    try {
      await _supabase.auth.signOut();
    } on AuthException catch (error) {
      return ReturnResult.error(error.message);
    } on Exception catch (error) {
      return ReturnResult.error(error.toString());
    }
    return const ReturnResult.ok(message: 'Signed out from BookHive.');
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
    final fullName = profile['full_name'] as String? ?? '';
    final username = profile['username'] as String? ?? '';
    if (username != fullName) {
      await _supabase
          .from('profiles')
          .update({'username': fullName})
          .eq('id', authUser.id)
          .select('id')
          .single();
    }
    return UserModel(
      id: authUser.id,
      fullName: fullName,
      username: fullName,
      email: authUser.email ?? '',
      phone: profile['phone'] as String? ?? '',
      bio: profile['bio'] as String? ?? '',
      city: profile['city'] as String? ?? '',
      avatarUrl: profile['avatar_url'] as String?,
      memberSinceYear:
          DateTime.tryParse(profile['created_at'] as String? ?? '')?.year ?? 0,
    );
  }
}
