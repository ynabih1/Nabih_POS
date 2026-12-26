import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/pos_models.dart';

class StorageService {
  static const String storageKey = 'nabih_pos_state_v3';

  Future<PosStateSnapshot> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw == null || raw.trim().isEmpty) {
        return const PosStateSnapshot.empty();
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        return PosStateSnapshot.fromJson(decoded);
      }
      if (decoded is Map) {
        return PosStateSnapshot.fromJson(Map<String, Object?>.from(decoded));
      }
      return const PosStateSnapshot.empty();
    } catch (_) {
      return const PosStateSnapshot.empty();
    }
  }

  Future<bool> save(PosStateSnapshot snapshot) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(snapshot.toJson());
      return await prefs.setString(storageKey, encoded);
    } catch (_) {
      return false;
    }
  }
}
