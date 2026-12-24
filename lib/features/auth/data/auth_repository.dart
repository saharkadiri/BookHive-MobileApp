import '../../../core/config/app_config.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';
import '../../../core/services/media_service.dart';
import '../../../core/utils/network_errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  final SupabaseClient _supabase;

  AuthRepository(this._supabase);

  Future<UserModel?> restoreSession() async {
    final authUser = _supabase.auth.currentUser;
    if (authUser == null) return null;
    try {
      return await _loadProfile(authUser);
    } catch (error) {
      if (!isOfflineError(error)) rethrow;
      // Still signed in: open the app with what the session knows.
      return UserModel(
        id: authUser.id,
        fullName: authUser.userMetadata?['full_name'] as String? ?? '',
        username: '',
        email: authUser.email ?? '',
        phone: '',
      );
    }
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
      return const ReturnResult.error('Please enter valid account details.');
    }

    try {
      final response = await _supabase.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: AppConfig.authRedirectUrl,
        data: {
          'full_name': fullName.trim(),
          // The database copies these into the profile, so the phone number is
          // kept even when the email must be confirmed first.
          if (phone.trim().isNotEmpty) 'phone': phone.trim(),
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
      final user = await _loadProfile(authUser);
      return ReturnResult.ok(message: 'Account created!', data: user);
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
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
    } on Exception catch (error) {
      return ReturnResult.error(errorMessage(error));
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
      return const ReturnResult.error('Sign in to add a profile image.');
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

  /// Emails a link that opens the app on the new-password screen.
  Future<ReturnResult<void>> sendPasswordReset({required String email}) async {
    try {
      await _supabase.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: AppConfig.authRedirectUrl,
      );
      return const ReturnResult.ok(message: 'Email sent.');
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

  Future<ReturnResult<void>> logout() async {
    try {
      await _supabase.auth.signOut(scope: SignOutScope.local);
      return const ReturnResult.ok(message: 'Signed out from BookHive.');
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
    // Ratings and counts come from the same view other readers see.
    final public = await _supabase
        .from('public_profiles')
        .select()
        .eq('id', authUser.id)
        .maybeSingle();
    final stats = UserModel.fromPublicRow({...?public, ...profile});
    return stats.copyWith(
      email: authUser.email ?? '',
      phone: profile['phone'] as String? ?? '',
    );
  }
}
