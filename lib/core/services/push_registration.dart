import 'dart:async';

import 'package:flutter/foundation.dart';

class PushRegistration {
  final Future<void> Function() register;

  final Future<void> Function(String userId, String deviceId) save;

  final Future<bool> Function() isOnline;
  final String? Function() currentUserId;

  static const retryAfter = Duration(seconds: 30);
  static const _giveUpAfter = Duration(seconds: 30);

  PushRegistration({
    required this.register,
    required this.save,
    required this.isOnline,
    required this.currentUserId,
  });

  String? _deviceId;
  (String, String)? _saved;
  Timer? _retry;
  bool _busy = false;
  bool _again = false;
  bool _paused = false;

  String? get deviceId => _deviceId;

  (String, String)? get _unsaved {
    final userId = currentUserId();
    final deviceId = _deviceId;
    if (userId == null || deviceId == null) return null;
    return _saved == (userId, deviceId) ? null : (userId, deviceId);
  }

  void registered(String deviceId) {
    _deviceId = deviceId;
    run();
  }

  void forgetSaved() => _saved = null;

  void pause() {
    _paused = true;
    _retry?.cancel();
  }

  Future<void> resume() {
    _paused = false;
    return run();
  }

  Future<void> run() async {
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    _retry?.cancel();
    do {
      _again = false;
      try {
        await _attempt();
      } catch (error) {
        debugPrint('Push registration will be tried again: $error');
      }
    } while (_again);
    _busy = false;
    if (!_paused && (_deviceId == null || _unsaved != null)) {
      _retry = Timer(retryAfter, run);
    }
  }

  Future<void> _attempt() async {
    if (_deviceId != null && _unsaved == null) return;
    if (!await isOnline()) return;
    if (_deviceId == null) await register().timeout(_giveUpAfter);
    final unsaved = _unsaved;
    if (unsaved == null) return;
    await save(unsaved.$1, unsaved.$2).timeout(_giveUpAfter);
    if (currentUserId() == unsaved.$1) _saved = unsaved;
  }
}
