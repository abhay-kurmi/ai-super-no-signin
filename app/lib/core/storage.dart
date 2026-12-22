import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Anonymous local-first storage — ZERO sign-in or personal account data required.
class LocalStore {
  static const _kInstallId = 'ai_super_installation_id';
  static const _kState = 'ai_super_local_state_v1';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    if ((_prefs!.getString(_kInstallId) ?? '').isEmpty) {
      await _prefs!.setString(_kInstallId, const Uuid().v4());
    }
  }

  String get installationId {
    final existing = _prefs?.getString(_kInstallId);
    if (existing != null && existing.isNotEmpty) return existing;
    return 'local-pending';
  }

  Future<String> rotateInstallationId() async {
    final next = const Uuid().v4();
    await _prefs?.setString(_kInstallId, next);
    return next;
  }

  Map<String, dynamic>? loadSnapshot() {
    final raw = _prefs?.getString(_kState);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSnapshot(Map<String, dynamic> snapshot) async {
    await _prefs?.setString(_kState, jsonEncode(snapshot));
  }

  int estimatedBytes() {
    final raw = _prefs?.getString(_kState) ?? '';
    return utf8.encode(raw).length;
  }

  Future<void> clearAll() async {
    await _prefs?.remove(_kState);
  }
}
