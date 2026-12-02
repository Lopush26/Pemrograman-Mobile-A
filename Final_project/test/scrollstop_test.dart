import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:scrollstop/models/scroll_models.dart';
import 'package:scrollstop/services/challenge_engine.dart';
import 'package:scrollstop/services/native_bridge_service.dart';
import 'package:scrollstop/services/storage_service.dart';
import 'package:scrollstop/state/scroll_controller_state.dart';
import 'package:scrollstop/theme/app_theme.dart';
import 'package:scrollstop/widgets/tier_dynamic_icon.dart';

class _FakeNativeBridgeService extends NativeBridgeService {
  final StreamController<NativeEvent> controller =
      StreamController<NativeEvent>.broadcast();

  bool challengeResolved = false;
  String? lastUnlockReason;
  int goHomeCalls = 0;

  @override
  Stream<NativeEvent> get events => controller.stream;

  @override
  Future<PermissionStatus> getPermissions() async =>
      const PermissionStatus(accessibility: true, overlay: true);

  @override
  Future<void> updateConfig({
    required ScrollConfig config,
    required ScrollStateSnapshot snapshot,
  }) async {}

  @override
  Future<void> resolveChallenge() async {
    challengeResolved = true;
  }

  @override
  Future<void> unlockSession(String reason) async {
    lastUnlockReason = reason;
  }

  @override
  Future<void> triggerGoHome() async {
    goHomeCalls += 1;
  }

  @override
  Future<Map<String, dynamic>?> getNativeSnapshot() async => null;

  @override
  void dispose() {
    controller.close();
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ScrollTier', () {
    test('memetakan rasio ke 4 tingkat status secara akurat', () {
      expect(ScrollTier.fromRatio(0.0), ScrollTier.calm);
      expect(ScrollTier.fromRatio(0.39), ScrollTier.calm);
      expect(ScrollTier.fromRatio(0.40), ScrollTier.notice);
      expect(ScrollTier.fromRatio(0.74), ScrollTier.notice);
      expect(ScrollTier.fromRatio(0.75), ScrollTier.strain);
      expect(ScrollTier.fromRatio(0.99), ScrollTier.strain);
      expect(ScrollTier.fromRatio(1.0), ScrollTier.locked);
      expect(ScrollTier.fromRatio(0.10, isLocked: true), ScrollTier.locked);
    });
  });

  group('ChallengeEngine', () {
    test('menghasilkan soal valid untuk semua kategori dan memvalidasi jawaban', () {
      final engine = ChallengeEngine(random: Random(42));

      for (int i = 0; i < ChallengeCategory.values.length; i++) {
        final q = engine.generateCheckpointChallenge(seedIndex: i);
        expect(q.prompt.trim(), isNotEmpty);
        expect(engine.validateAnswer(q, q.expectedAnswer.toString()), isTrue);
        expect(engine.validateAnswer(q, '${q.expectedAnswer + 1}'), isFalse);
        expect(engine.validateAnswer(q, 'bukan_angka'), isFalse);
      }

      final emergency = engine.generateEmergencyChallenge();
      expect(emergency.isEmergency, isTrue);
      expect(
        engine.validateAnswer(emergency, emergency.expectedAnswer.toString()),
        isTrue,
      );
    });

    test('menghitung cooldown penalti bertingkat saat jawaban salah', () {
      final engine = ChallengeEngine();
      expect(engine.cooldownSecondsForAttempt(0), 0);
      expect(engine.cooldownSecondsForAttempt(1), 5);
      expect(engine.cooldownSecondsForAttempt(2), 10);
      expect(engine.cooldownSecondsForAttempt(3), 15);
    });
  });

  group('StorageService', () {
    test('mereset counter harian otomatis ketika tanggal kalender berganti', () async {
      final storage = StorageService();
      final yesterday = DateTime(2026, 11, 30);
      final today = DateTime(2026, 12, 1);

      final snap = ScrollStateSnapshot(
        sessionCount: 25,
        dailyCount: 90,
        isLocked: true,
        lockReason: 'daily',
        pendingChallenge: true,
        dateKey: StorageService.todayDateKey(yesterday),
      );
      await storage.saveSnapshot(snap);

      final reloaded = await storage.loadSnapshot(now: today);
      expect(reloaded.dailyCount, 0);
      expect(reloaded.sessionCount, 0);
      expect(reloaded.isLocked, isFalse);
      expect(reloaded.pendingChallenge, isFalse);
      expect(reloaded.dateKey, StorageService.todayDateKey(today));
    });
  });

  group('ScrollControllerState', () {
    test('menangani event native scroll, challenge, lock, dan emergency unlock', () async {
      final storage = StorageService();
      final bridge = _FakeNativeBridgeService();
      final engine = ChallengeEngine(random: Random(7));
      final state = ScrollControllerState(
        storageService: storage,
        nativeBridge: bridge,
        challengeEngine: engine,
      );

      await state.initialize();
      await state.toggleMonitoring(true);

      bridge.controller.add(
        const NativeEvent(
          eventType: 'scroll_increment',
          sessionCount: 15,
          dailyCount: 15,
          tier: ScrollTier.notice,
          packageName: 'com.instagram.android',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(state.snapshot.sessionCount, 15);
      expect(state.currentTier, ScrollTier.notice);

      bridge.controller.add(
        const NativeEvent(
          eventType: 'challenge_required',
          sessionCount: 20,
          dailyCount: 20,
          packageName: 'com.instagram.android',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(state.snapshot.pendingChallenge, isTrue);
      expect(state.activeChallenge, isNotNull);

      await state.completeChallenge();
      expect(state.snapshot.pendingChallenge, isFalse);
      expect(bridge.challengeResolved, isTrue);

      bridge.controller.add(
        const NativeEvent(
          eventType: 'limit_reached',
          scope: 'session',
          sessionCount: 30,
          dailyCount: 30,
          packageName: 'com.instagram.android',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(state.snapshot.isLocked, isTrue);
      expect(state.currentTier, ScrollTier.locked);

      await state.performEmergencyUnlock('Pekerjaan / Referensi');
      expect(state.snapshot.isLocked, isFalse);
      expect(state.snapshot.sessionCount, 0);
      expect(state.unlockLogs.length, 1);
      expect(state.unlockLogs.first.reason, 'Pekerjaan / Referensi');
      expect(bridge.lastUnlockReason, 'Pekerjaan / Referensi');

      state.dispose();
      bridge.dispose();
    });
  });

  testWidgets('TierDynamicIcon merender keempat tier tanpa error', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme(),
        home: const Scaffold(
          body: Row(
            children: [
              TierDynamicIcon(tier: ScrollTier.calm, progress: 0.2),
              TierDynamicIcon(tier: ScrollTier.notice, progress: 0.5),
              TierDynamicIcon(tier: ScrollTier.strain, progress: 0.85),
              TierDynamicIcon(tier: ScrollTier.locked, progress: 1.0),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(TierDynamicIcon), findsNWidgets(4));
  });
}
