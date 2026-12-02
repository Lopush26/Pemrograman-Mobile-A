import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';

import '../models/scroll_models.dart';
import '../services/challenge_engine.dart';
import '../services/native_bridge_service.dart';
import '../services/storage_service.dart';

/// Manajemen state terpusat yang menyinkronkan konfigurasi, counter, status kunci,
/// checkpoint tantangan kognitif, dan riwayat unlock antara Flutter & Android Native.
class ScrollControllerState extends ChangeNotifier {
  ScrollControllerState({
    required StorageService storageService,
    required NativeBridgeService nativeBridge,
    required this.challengeEngine,
  })  : _storage = storageService,
        _native = nativeBridge;

  final StorageService _storage;
  final NativeBridgeService _native;
  final ChallengeEngine challengeEngine;

  StreamSubscription<NativeEvent>? _eventSub;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  ScrollConfig _config = const ScrollConfig();
  ScrollConfig get config => _config;

  ScrollStateSnapshot _snapshot = ScrollStateSnapshot(
    dateKey: StorageService.todayDateKey(),
  );
  ScrollStateSnapshot get snapshot => _snapshot;

  PermissionStatus _permissions = const PermissionStatus();
  PermissionStatus get permissions => _permissions;

  List<UnlockLogEntry> _unlockLogs = const [];
  List<UnlockLogEntry> get unlockLogs => _unlockLogs;

  ChallengeQuestion? _activeChallenge;
  ChallengeQuestion? get activeChallenge => _activeChallenge;

  String? _requestedOverlayRoute;
  String? get requestedOverlayRoute => _requestedOverlayRoute;

  ScrollTier get currentTier => _snapshot.tierFor(_config);
  double get currentProgress => _snapshot.dominantRatio(_config);
  int get remainingToChallenge => _snapshot.videosUntilNextChallenge(_config);

  Future<void> initialize() async {
    if (_isInitialized) return;

    final results = await Future.wait<dynamic>([
      _storage.loadConfig(),
      _storage.loadSnapshot(),
      _storage.loadUnlockLogs(),
      _native.getPermissions(),
    ]);

    _config = results[0] as ScrollConfig;
    _snapshot = results[1] as ScrollStateSnapshot;
    _unlockLogs = results[2] as List<UnlockLogEntry>;
    _permissions = results[3] as PermissionStatus;

    _isInitialized = true;
    notifyListeners();

    _eventSub?.cancel();
    _eventSub = _native.events.listen(_handleNativeEvent);

    await _reconcileFromNativeSnapshot();
    await _syncConfigToNative();

    if (_snapshot.pendingChallenge && _activeChallenge == null) {
      _activeChallenge = challengeEngine.generateCheckpointChallenge();
    }
    notifyListeners();
  }

  /// Menarik snapshot terbaru dari Android Native saat aplikasi kembali aktif
  /// agar hitungan yang terjadi di latar belakang tetap akurat.
  Future<void> refreshOnResume() async {
    _snapshot = _storage.ensureDailyReset(_snapshot);
    _permissions = await _native.getPermissions();
    await _reconcileFromNativeSnapshot();
    await _syncConfigToNative();

    if (_snapshot.pendingChallenge && _activeChallenge == null) {
      _activeChallenge = challengeEngine.generateCheckpointChallenge();
    }
    notifyListeners();
  }

  Future<void> _reconcileFromNativeSnapshot() async {
    final nativeMap = await _native.getNativeSnapshot();
    if (nativeMap == null) return;

    final nativeDate = nativeMap['dateKey']?.toString() ?? StorageService.todayDateKey();
    final today = StorageService.todayDateKey();
    if (nativeDate != today) return;

    final nativeSession = (nativeMap['sessionCount'] as num?)?.toInt();
    final nativeDaily = (nativeMap['dailyCount'] as num?)?.toInt();
    final nativeLocked = nativeMap['isLocked'] as bool?;
    final nativeLockReason = nativeMap['lockReason'] as String?;
    final nativePendingChallenge = nativeMap['pendingChallenge'] as bool?;

    _snapshot = _snapshot.copyWith(
      sessionCount: nativeSession != null ? max(_snapshot.sessionCount, nativeSession) : null,
      dailyCount: nativeDaily != null ? max(_snapshot.dailyCount, nativeDaily) : null,
      isLocked: nativeLocked ?? _snapshot.isLocked,
      lockReason: nativeLockReason ?? _snapshot.lockReason,
      clearLockReason: nativeLocked == false,
      pendingChallenge: nativePendingChallenge ?? _snapshot.pendingChallenge,
      dateKey: today,
    );
    await _storage.saveSnapshot(_snapshot);
  }

  void _handleNativeEvent(NativeEvent event) {
    _snapshot = _storage.ensureDailyReset(_snapshot);

    switch (event.eventType) {
      case 'scroll_increment':
        _snapshot = _snapshot.copyWith(
          sessionCount: event.sessionCount ?? (_snapshot.sessionCount + 1),
          dailyCount: event.dailyCount ?? (_snapshot.dailyCount + 1),
          lastPackageName: event.packageName,
          dateKey: StorageService.todayDateKey(),
        );
        _storage.saveSnapshot(_snapshot);
        notifyListeners();
        break;

      case 'challenge_required':
        _snapshot = _snapshot.copyWith(
          sessionCount: event.sessionCount ?? _snapshot.sessionCount,
          dailyCount: event.dailyCount ?? _snapshot.dailyCount,
          pendingChallenge: true,
          lastPackageName: event.packageName,
          dateKey: StorageService.todayDateKey(),
        );
        _activeChallenge ??= challengeEngine.generateCheckpointChallenge();
        _requestedOverlayRoute = 'open_challenge';
        _storage.saveSnapshot(_snapshot);
        notifyListeners();
        break;

      case 'limit_reached':
        _snapshot = _snapshot.copyWith(
          sessionCount: event.sessionCount ?? _snapshot.sessionCount,
          dailyCount: event.dailyCount ?? _snapshot.dailyCount,
          isLocked: true,
          lockReason: event.scope ?? 'session',
          pendingChallenge: false,
          lastPackageName: event.packageName,
          dateKey: StorageService.todayDateKey(),
        );
        _requestedOverlayRoute = 'open_lock';
        _storage.saveSnapshot(_snapshot);
        notifyListeners();
        break;

      case 'overlay_action':
        if (event.action == 'open_challenge') {
          _activeChallenge ??= challengeEngine.generateCheckpointChallenge();
          _requestedOverlayRoute = 'open_challenge';
        } else if (event.action == 'open_lock') {
          _requestedOverlayRoute = 'open_lock';
        }
        notifyListeners();
        break;
    }
  }

  void consumeOverlayRouteRequest() {
    _requestedOverlayRoute = null;
  }

  Future<void> requestAccessibilityPermission() =>
      _native.requestAccessibilityPermission();

  Future<void> requestOverlayPermission() =>
      _native.requestOverlayPermission();

  Future<void> toggleMonitoring(bool enabled) async {
    _config = _config.copyWith(isEnabled: enabled);
    await _storage.saveConfig(_config);
    await _syncConfigToNative();
    notifyListeners();
  }

  Future<void> updateLimits({
    int? sessionLimit,
    int? dailyLimit,
    int? challengeInterval,
  }) async {
    _config = _config.copyWith(
      sessionLimit: sessionLimit,
      dailyLimit: dailyLimit,
      challengeInterval: challengeInterval,
    );
    await _storage.saveConfig(_config);
    await _syncConfigToNative();
    notifyListeners();
  }

  Future<void> addTargetPackage(String packageName) async {
    final cleaned = packageName.trim();
    if (cleaned.isEmpty || _config.targetPackages.contains(cleaned)) return;

    final updated = [..._config.targetPackages, cleaned];
    _config = _config.copyWith(targetPackages: updated);
    await _storage.saveConfig(_config);
    await _syncConfigToNative();
    notifyListeners();
  }

  Future<void> removeTargetPackage(String packageName) async {
    final updated = _config.targetPackages.where((p) => p != packageName).toList();
    _config = _config.copyWith(targetPackages: updated);
    await _storage.saveConfig(_config);
    await _syncConfigToNative();
    notifyListeners();
  }

  Future<void> resetCounters({bool includeDaily = false}) async {
    _snapshot = _snapshot.copyWith(
      sessionCount: 0,
      dailyCount: includeDaily ? 0 : _snapshot.dailyCount,
      isLocked: false,
      clearLockReason: true,
      pendingChallenge: false,
      dateKey: StorageService.todayDateKey(),
    );
    _activeChallenge = null;
    await _storage.saveSnapshot(_snapshot);
    await _syncConfigToNative();
    notifyListeners();
  }

  /// Memicu tantangan secara manual (berguna untuk uji cepat atau checkpoint aktif).
  void triggerManualChallenge() {
    _activeChallenge = challengeEngine.generateCheckpointChallenge();
    _snapshot = _snapshot.copyWith(pendingChallenge: true);
    _storage.saveSnapshot(_snapshot);
    notifyListeners();
  }

  /// Simulasi penambahan scroll di emulator untuk menguji perubahan tier,
  /// checkpoint kelipatan N, serta penguncian batas secara cepat.
  Future<void> simulateScroll({int count = 1}) async {
    if (_snapshot.isLocked || _snapshot.pendingChallenge || count <= 0) return;

    final nextSession = _snapshot.sessionCount + count;
    final nextDaily = _snapshot.dailyCount + count;

    if (nextDaily >= _config.dailyLimit) {
      _snapshot = _snapshot.copyWith(
        sessionCount: nextSession,
        dailyCount: nextDaily,
        isLocked: true,
        lockReason: 'daily',
        pendingChallenge: false,
        dateKey: StorageService.todayDateKey(),
      );
    } else if (nextSession >= _config.sessionLimit) {
      _snapshot = _snapshot.copyWith(
        sessionCount: nextSession,
        dailyCount: nextDaily,
        isLocked: true,
        lockReason: 'session',
        pendingChallenge: false,
        dateKey: StorageService.todayDateKey(),
      );
    } else if (_config.challengeInterval > 0 &&
        nextSession > 0 &&
        nextSession % _config.challengeInterval == 0) {
      _activeChallenge = challengeEngine.generateCheckpointChallenge();
      _snapshot = _snapshot.copyWith(
        sessionCount: nextSession,
        dailyCount: nextDaily,
        pendingChallenge: true,
        dateKey: StorageService.todayDateKey(),
      );
    } else {
      _snapshot = _snapshot.copyWith(
        sessionCount: nextSession,
        dailyCount: nextDaily,
        dateKey: StorageService.todayDateKey(),
      );
    }

    await _storage.saveSnapshot(_snapshot);
    await _syncConfigToNative();
    notifyListeners();
  }

  /// Menyelesaikan tantangan kognitif kelipatan N dan membuka kembali izin scroll.
  Future<void> completeChallenge() async {
    _snapshot = _snapshot.copyWith(pendingChallenge: false);
    _activeChallenge = null;
    await _storage.saveSnapshot(_snapshot);
    await _native.resolveChallenge();
    await _syncConfigToNative();
    notifyListeners();
  }

  /// Menyelesaikan emergency unlock anti-impulsif, membuka kunci, dan mencatat ke log.
  Future<void> performEmergencyUnlock(String reason) async {
    final scope = _snapshot.lockReason ?? 'session';
    final entry = UnlockLogEntry(
      timestampIso: DateTime.now().toIso8601String(),
      reason: reason.trim().isEmpty ? 'Keperluan mendesak' : reason.trim(),
      scope: scope,
      sessionCount: _snapshot.sessionCount,
      dailyCount: _snapshot.dailyCount,
    );

    _unlockLogs = await _storage.appendUnlockLog(entry);

    if (scope == 'daily') {
      // Tambah kuota ekstensi darurat terukur (+15 video) agar tidak langsung terkunci ulang
      final extendedDaily = max(_config.dailyLimit, _snapshot.dailyCount + 15);
      _config = _config.copyWith(dailyLimit: extendedDaily);
      await _storage.saveConfig(_config);
    }

    _snapshot = _snapshot.copyWith(
      sessionCount: 0,
      isLocked: false,
      clearLockReason: true,
      pendingChallenge: false,
      dateKey: StorageService.todayDateKey(),
    );
    _activeChallenge = null;

    await _storage.saveSnapshot(_snapshot);
    await _native.unlockSession(entry.reason);
    await _syncConfigToNative();
    notifyListeners();
  }

  Future<void> goHome() => _native.triggerGoHome();

  Future<void> _syncConfigToNative() {
    return _native.updateConfig(config: _config, snapshot: _snapshot);
  }

  @override
  void dispose() {
    _eventSub?.cancel();
    super.dispose();
  }
}
