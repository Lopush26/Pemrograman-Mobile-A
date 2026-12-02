import 'dart:async';
import 'package:flutter/services.dart';

import '../models/scroll_models.dart';

/// Pembungkus komunikasi dua arah Flutter <-> Android Native (Kotlin)
/// melalui MethodChannel ('com.scrollstop.app/control') dan EventChannel ('com.scrollstop.app/events').
class NativeBridgeService {
  NativeBridgeService({
    MethodChannel? controlChannel,
    EventChannel? eventChannel,
  })  : _controlChannel = controlChannel ?? const MethodChannel(_controlChannelName),
        _eventChannel = eventChannel ?? const EventChannel(_eventsChannelName);

  static const String _controlChannelName = 'com.scrollstop.app/control';
  static const String _eventsChannelName = 'com.scrollstop.app/events';

  final MethodChannel _controlChannel;
  final EventChannel _eventChannel;

  StreamController<NativeEvent>? _eventStreamController;
  StreamSubscription<dynamic>? _nativeSubscription;
  Timer? _reconnectTimer;

  Stream<NativeEvent> get events {
    _eventStreamController ??= StreamController<NativeEvent>.broadcast(
      onListen: _subscribeNativeStream,
      onCancel: _disposeNativeSubscription,
    );
    return _eventStreamController!.stream;
  }

  void _subscribeNativeStream() {
    _nativeSubscription?.cancel();
    _nativeSubscription = _eventChannel.receiveBroadcastStream().listen(
      (dynamic rawEvent) {
        final parsed = NativeEvent.tryParse(rawEvent);
        if (parsed != null && _eventStreamController?.isClosed == false) {
          _eventStreamController!.add(parsed);
        }
      },
      onError: (Object error) {
        // Jadwalkan penyambungan ulang secara aman bila stream terputus
        _scheduleReconnect();
      },
      onDone: _scheduleReconnect,
      cancelOnError: false,
    );
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    if (_eventStreamController == null ||
        _eventStreamController!.isClosed ||
        !_eventStreamController!.hasListener) {
      return;
    }
    _reconnectTimer = Timer(const Duration(seconds: 2), () {
      if (_eventStreamController != null &&
          !_eventStreamController!.isClosed &&
          _eventStreamController!.hasListener) {
        _subscribeNativeStream();
      }
    });
  }

  void _disposeNativeSubscription() {
    _reconnectTimer?.cancel();
    _nativeSubscription?.cancel();
    _nativeSubscription = null;
  }

  Future<PermissionStatus> getPermissions() async {
    try {
      final result = await _controlChannel.invokeMapMethod<dynamic, dynamic>('getPermissions');
      return PermissionStatus.fromMap(result);
    } on PlatformException {
      return const PermissionStatus();
    } on MissingPluginException {
      return const PermissionStatus();
    }
  }

  Future<void> requestAccessibilityPermission() async {
    try {
      await _controlChannel.invokeMethod<void>('requestAccessibilityPermission');
    } on PlatformException {
      // Abaikan jika platform tidak mendukung
    } on MissingPluginException {
      // Abaikan pada environment non-Android/test
    }
  }

  Future<void> requestOverlayPermission() async {
    try {
      await _controlChannel.invokeMethod<void>('requestOverlayPermission');
    } on PlatformException {
      // Abaikan jika platform tidak mendukung
    } on MissingPluginException {
      // Abaikan pada environment non-Android/test
    }
  }

  Future<void> updateConfig({
    required ScrollConfig config,
    required ScrollStateSnapshot snapshot,
  }) async {
    final payload = <String, dynamic>{
      'isEnabled': config.isEnabled,
      'sessionLimit': config.sessionLimit,
      'dailyLimit': config.dailyLimit,
      'challengeInterval': config.challengeInterval,
      'targetPackages': config.targetPackages,
      'sessionCount': snapshot.sessionCount,
      'dailyCount': snapshot.dailyCount,
      'isLocked': snapshot.isLocked,
      'lockReason': snapshot.lockReason,
    };

    try {
      await _controlChannel.invokeMethod<void>('updateConfig', payload);
    } on PlatformException {
      // Tetap tangguh bila service belum aktif
    } on MissingPluginException {
      // Aman saat dijalankan di unit test
    }
  }

  Future<void> resolveChallenge() async {
    try {
      await _controlChannel.invokeMethod<void>('resolveChallenge');
    } on PlatformException {
      // Abaikan error platform
    } on MissingPluginException {
      // Aman saat dijalankan di unit test
    }
  }

  Future<void> unlockSession(String reason) async {
    try {
      await _controlChannel.invokeMethod<void>('unlockSession', {'reason': reason});
    } on PlatformException {
      // Abaikan error platform
    } on MissingPluginException {
      // Aman saat dijalankan di unit test
    }
  }

  Future<void> triggerGoHome() async {
    try {
      await _controlChannel.invokeMethod<void>('triggerGoHome');
    } on PlatformException {
      // Abaikan error platform
    } on MissingPluginException {
      // Aman saat dijalankan di unit test
    }
  }

  Future<Map<String, dynamic>?> getNativeSnapshot() async {
    try {
      final map = await _controlChannel.invokeMapMethod<String, dynamic>('getNativeSnapshot');
      return map;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  void dispose() {
    _disposeNativeSubscription();
    _eventStreamController?.close();
    _eventStreamController = null;
  }
}
