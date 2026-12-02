import 'package:flutter/material.dart';

import '../models/scroll_models.dart';
import '../services/challenge_engine.dart';
import '../state/scroll_controller_state.dart';
import '../theme/app_theme.dart';
import '../widgets/tier_dynamic_icon.dart';
import 'challenge_screen.dart';
import 'lock_screen.dart';
import 'settings_screen.dart';

/// Dashboard utama ScrollStop berestetika Tactile Editorial Utility:
/// status izin sistem, sakelar pemantauan, instrumen counter sesi & harian,
/// progres menuju checkpoint kelipatan N, dan log ringkas buka kunci darurat.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.state,
    required this.engine,
  });

  final ScrollControllerState state;
  final ChallengeEngine engine;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final cfg = state.config;
    final snap = state.snapshot;
    final perms = state.permissions;
    final tier = state.currentTier;

    final sessionRatio = snap.sessionRatio(cfg).clamp(0.0, 1.0);
    final dailyRatio = snap.dailyRatio(cfg).clamp(0.0, 1.0);
    final sessionPct = (sessionRatio * 100).round();
    final dailyPct = (dailyRatio * 100).round();
    final toNextChallenge = state.remainingToChallenge;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ScrollStop'),
        actions: [
          IconButton(
            tooltip: 'Segarkan status',
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: state.refreshOnResume,
          ),
          IconButton(
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.tune, size: 20),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SettingsScreen(state: state),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Banner aksi prioritas bila challenge tertunda atau sesi terkunci
            if (snap.isLocked) ...[
              HairlineCard(
                backgroundColor: p.lockedBg,
                borderColor: p.locked.withValues(alpha: 0.45),
                child: Row(
                  children: [
                    TierDynamicIcon(
                      tier: ScrollTier.locked,
                      progress: 1.0,
                      size: 38,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Status Terkunci (${snap.lockReason == 'daily' ? 'Harian' : 'Sesi'})',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: p.locked,
                            ),
                          ),
                          Text(
                            'Akses feed video pendek sedang diblokir.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.locked,
                        foregroundColor: p.surface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => LockScreen(
                              state: state,
                              engine: engine,
                            ),
                          ),
                        );
                      },
                      child: const Text('Buka'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ] else if (snap.pendingChallenge) ...[
              HairlineCard(
                backgroundColor: p.noticeBg,
                borderColor: p.notice.withValues(alpha: 0.45),
                child: Row(
                  children: [
                    TierDynamicIcon(
                      tier: ScrollTier.notice,
                      progress: state.currentProgress,
                      size: 38,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tantangan Kognitif Tertunda',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: p.notice,
                            ),
                          ),
                          Text(
                            'Selesaikan soal verifikasi untuk melanjutkan.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.notice,
                        foregroundColor: p.surface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      onPressed: () {
                        ChallengeScreen.showAsModal(
                          context,
                          state: state,
                          engine: engine,
                        );
                      },
                      child: const Text('Jawab'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Status izin sistem Android
            Text(
              'IZIN SISTEM ANDROID',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 8),
            HairlineCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _PermissionRow(
                    title: 'Layanan Aksesibilitas',
                    subtitle: 'Deteksi perpindahan video & aksi kembali ke beranda',
                    granted: perms.accessibility,
                    onRequest: state.requestAccessibilityPermission,
                  ),
                  const Divider(),
                  _PermissionRow(
                    title: 'Overlay Mengambang',
                    subtitle: 'Tampilkan floating pill & blokir layar penuh',
                    granted: perms.overlay,
                    onRequest: state.requestOverlayPermission,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Kontrol aktif/nonaktif pemantauan
            HairlineCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pemantauan Real-Time',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          cfg.isEnabled
                              ? 'Aktif pada ${cfg.targetPackages.length} aplikasi target'
                              : 'Nonaktif • Pill mengambang disembunyikan',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: cfg.isEnabled,
                    activeTrackColor: p.calm,
                    onChanged: (value) async {
                      if (value && !perms.allGranted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Aktifkan izin Aksesibilitas & Overlay agar deteksi dan pill berjalan.',
                            ),
                          ),
                        );
                      }
                      await state.toggleMonitoring(value);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Instrumen counter sesi & harian
            Text(
              'INSTRUMEN KUOTA PEMAKAIAN',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 8),
            HairlineCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      TierDynamicIcon(
                        tier: tier,
                        progress: state.currentProgress,
                        size: 50,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tier.code,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: p.tierColor(tier)),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Status: ${tier.label}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${(state.currentProgress * 100).round()}%',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: p.tierColor(tier),
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Meter Sesi
                  _QuotaBar(
                    label: 'Sesi Berjalan',
                    count: snap.sessionCount,
                    limit: cfg.sessionLimit,
                    percent: sessionPct,
                    ratio: sessionRatio,
                    color: p.tierColor(
                      ScrollTier.fromRatio(sessionRatio, isLocked: snap.isLocked),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Meter Harian
                  _QuotaBar(
                    label: 'Akumulasi Harian (${snap.dateKey})',
                    count: snap.dailyCount,
                    limit: cfg.dailyLimit,
                    percent: dailyPct,
                    ratio: dailyRatio,
                    color: p.tierColor(
                      ScrollTier.fromRatio(dailyRatio, isLocked: snap.isLocked),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 14),

                  // Checkpoint menuju kelipatan N
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CHECKPOINT BERIKUTNYA',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              toNextChallenge == 0 && snap.pendingChallenge
                                  ? 'Checkpoint kelipatan ${cfg.challengeInterval} aktif'
                                  : '$toNextChallenge video lagi (kelipatan ${cfg.challengeInterval})',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          state.triggerManualChallenge();
                          ChallengeScreen.showAsModal(
                            context,
                            state: state,
                            engine: engine,
                          );
                        },
                        child: const Text('Uji Tantangan'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: snap.challengeCycleProgress(cfg),
                      minHeight: 5,
                      backgroundColor: p.recessed,
                      color: p.notice,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Riwayat Emergency Unlock
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'RIWAYAT BUKA KUNCI DARURAT',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                Text(
                  '${state.unlockLogs.length} catatan',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (state.unlockLogs.isEmpty)
              HairlineCard(
                backgroundColor: p.recessed,
                child: Text(
                  'Belum ada riwayat buka kunci darurat.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else
              HairlineCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (int i = 0; i < state.unlockLogs.take(5).length; i++) ...[
                      if (i > 0) const Divider(),
                      _UnlockLogRow(entry: state.unlockLogs[i]),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onRequest,
  });

  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: granted ? p.calm : p.strain,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (granted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: p.calmBg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: p.calm.withValues(alpha: 0.4)),
              ),
              child: Text(
                'Aktif',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.calm,
                ),
              ),
            )
          else
            OutlinedButton(
              onPressed: onRequest,
              child: const Text('Aktifkan'),
            ),
        ],
      ),
    );
  }
}

class _QuotaBar extends StatelessWidget {
  const _QuotaBar({
    required this.label,
    required this.count,
    required this.limit,
    required this.percent,
    required this.ratio,
    required this.color,
  });

  final String label;
  final int count;
  final int limit;
  final int percent;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              '$count / $limit ($percent%)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: p.inkPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: p.recessed,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _UnlockLogRow extends StatelessWidget {
  const _UnlockLogRow({required this.entry});

  final UnlockLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final dt = entry.timestamp?.toLocal();
    final timeLabel = dt != null
        ? '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}'
        : entry.timestampIso;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.reason,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$timeLabel • ${entry.scope == 'daily' ? 'Batas Harian' : 'Batas Sesi'}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
          Text(
            'S:${entry.sessionCount} H:${entry.dailyCount}',
            style: TextStyle(
              fontSize: 12,
              color: p.inkSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
