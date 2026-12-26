import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class ProfileCache {
  static const _key = 'bookhive_my_profile_v1';
  static const _photoPixels = 256;

  final http.Client _client;

  ProfileCache([http.Client? client]) : _client = client ?? http.Client();

  Future<UserModel?> read(String userId) async {
    final saved = await _load();
    if (saved == null || saved['id'] != userId) return null;
    final photo = saved['photo'] as String?;
    final user = UserModel.fromJson(saved['profile'] as Map<String, dynamic>);
    return photo == null
        ? user
        : user.copyWith(avatarUrl: 'data:image/png;base64,$photo');
  }

  Future<void> save(UserModel user) async {
    final before = await _load();
    final isSamePhoto = before?['id'] == user.id &&
        (before?['profile'] as Map?)?['avatarUrl'] == user.avatarUrl;
    final photo = isSamePhoto ? before!['photo'] as String? : null;
    await _store(user, photo);
    final url = user.avatarUrl ?? '';
    if (photo != null || url.isEmpty) return;
    try {
      final downloaded = await _download(url);
      final now = await _load();
      final isCurrent = now?['id'] == user.id &&
          (now?['profile'] as Map?)?['avatarUrl'] == url;
      if (isCurrent) await _store(user, downloaded);
    } catch (error) {
      debugPrint('Profile picture was not saved: $error');
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  Future<Map<String, dynamic>?> _load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      return jsonDecode(prefs.getString(_key) ?? 'null')
          as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  Future<void> _store(UserModel user, String? photo) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({'id': user.id, 'profile': user.toJson(), 'photo': photo}),
    );
  }

  Future<String> _download(String url) async {
    final response = await _client.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw http.ClientException('Picture answered ${response.statusCode}');
    }
    final codec = await ui.instantiateImageCodec(
      response.bodyBytes,
      targetWidth: _photoPixels,
    );
    final image = (await codec.getNextFrame()).image;
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    codec.dispose();
    return base64Encode(bytes!.buffer.asUint8List());
  }
}
