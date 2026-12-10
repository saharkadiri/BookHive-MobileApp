import '../../../core/database/db_helper.dart';
import '../../../core/models/return_result.dart';
import '../../../core/models/user_model.dart';
import '../../../core/services/api_client.dart';

/// Repository handling authentication & user profile persistence
/// (offline-first SQLite/SharedPreferences + REST API sync).
class AuthRepository {
  final DbHelper _db;
  final ApiClient _api;

  AuthRepository(this._db, this._api);

  Future<UserModel?> restoreSession() async {
    await _db.init();
    return _db.isLoggedIn ? _db.currentUser : null;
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
      final res = await _api.postJson('/api/auth/login', {
        'email': email.trim(),
        'password': password,
      });
      final user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
      await _db.saveSession(user);
      return ReturnResult.ok(
        message: res['message']?.toString() ?? 'Welcome back to BookHive!',
        data: user,
      );
    } on ApiException catch (e) {
      return ReturnResult.error(e.message);
    } catch (_) {
      // Offline-first fallback using local DbHelper
      final user = _db.currentUser.copyWith(email: email.trim());
      await _db.saveSession(user);
      return ReturnResult.ok(
        message: 'Signed in locally (offline mode).',
        data: user,
      );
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
      final res = await _api.postJson('/api/auth/signup', {
        'fullName': fullName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
      });
      final user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
      await _db.saveSession(user);
      return ReturnResult.ok(
        message: res['message']?.toString() ?? 'Account created!',
        data: user,
      );
    } on ApiException catch (e) {
      return ReturnResult.error(e.message);
    } catch (_) {
      final handle = fullName
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]'), '')
          .padRight(4, 'x');
      final user = _db.currentUser.copyWith(
        fullName: fullName.trim(),
        username: handle,
        email: email.trim(),
        phone: phone.trim().isEmpty ? '+213 551 23 45 67' : phone.trim(),
      );
      await _db.saveSession(user);
      return ReturnResult.ok(
        message: 'Account created locally (offline mode).',
        data: user,
      );
    }
  }

  Future<ReturnResult<UserModel>> updateProfile(UserModel updated) async {
    await _db.saveSession(updated);
    try {
      final res = await _api.putJson('/api/auth/profile', updated.toJson());
      final synced = UserModel.fromJson(res['user'] as Map<String, dynamic>);
      await _db.saveSession(synced);
      return ReturnResult.ok(message: 'Profile updated.', data: synced);
    } catch (_) {
      return ReturnResult.ok(
        message: 'Profile saved locally.',
        data: updated,
      );
    }
  }

  Future<ReturnResult<void>> logout() async {
    await _db.clearSession();
    return const ReturnResult.ok(message: 'Signed out from BookHive.');
  }
}
