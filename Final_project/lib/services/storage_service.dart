import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/scroll_models.dart';

/// Penyimpanan persisten lokal berbasis SharedPreferences untuk konfigurasi,
/// counter harian dengan auto-reset ganti tanggal kalender lokal, status kunci,
/// dan riwayat emergency unlock.
class StorageService {
  static const String _configKey = 'scrollstop_config_v1';
  static const String _snapshotKey = 'scrollstop_snapshot_v1';
  static const String _unlockLogsKey = 'scrollstop_unlock_logs_v1';
  static const int _maxLogEntries = 50;

  /// Mengembalikan tanggal lokal dalam format YYYY-MM-DD.
  static String todayDateKey([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<ScrollConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_configKey);
    if (raw == null || raw.isEmpty) {
      return const ScrollConfig();
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return ScrollConfig.fromJson(decoded);
    } catch (_) {
      return const ScrollConfig();
    }
  }

  Future<void> saveConfig(ScrollConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_configKey, jsonEncode(config.toJson()));
  }

  Future<ScrollStateSnapshot> loadSnapshot({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final currentDay = todayDateKey(now);
    final raw = prefs.getString(_snapshotKey);
    if (raw == null || raw.isEmpty) {
      return ScrollStateSnapshot(dateKey: currentDay);
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final loaded = ScrollStateSnapshot.fromJson(
        decoded,
        fallbackDateKey: currentDay,
      );
      return ensureDailyReset(loaded, now: now);
    } catch (_) {
      return ScrollStateSnapshot(dateKey: currentDay);
    }
  }

  /// Mereset counter harian (dan kunci harian) secara otomatis ketika tanggal berganti.
  ScrollStateSnapshot ensureDailyReset(
    ScrollStateSnapshot snapshot, {
    DateTime? now,
  }) {
    final currentDay = todayDateKey(now);
    if (snapshot.dateKey == currentDay) {
      return snapshot;
    }

    final shouldClearLock = snapshot.lockReason == 'daily';
    return ScrollStateSnapshot(
      sessionCount: 0,
      dailyCount: 0,
      isLocked: shouldClearLock ? false : snapshot.isLocked,
      lockReason: shouldClearLock ? null : snapshot.lockReason,
      pendingChallenge: false,
      lastPackageName: snapshot.lastPackageName,
      dateKey: currentDay,
    );
  }

  Future<void> saveSnapshot(ScrollStateSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_snapshotKey, jsonEncode(snapshot.toJson()));
  }

  Future<List<UnlockLogEntry>> loadUnlockLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_unlockLogsKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(UnlockLogEntry.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<UnlockLogEntry>> appendUnlockLog(UnlockLogEntry entry) async {
    final existing = await loadUnlockLogs();
    final updated = [entry, ...existing].take(_maxLogEntries).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _unlockLogsKey,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
    return updated;
  }
}
