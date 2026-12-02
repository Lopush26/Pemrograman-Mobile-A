import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/scroll_models.dart';
import '../services/challenge_engine.dart';
import '../state/scroll_controller_state.dart';
import '../theme/app_theme.dart';
import '../widgets/tier_dynamic_icon.dart';
import 'challenge_screen.dart';
import 'lock_screen.dart';
import 'settings_screen.dart';

/// Dashboard utama ScrollStop berestetika Tactile Editorial Utility:
/// hero instrument card dengan counter menonjol, kontrol cepat simulasi/uji,
/// ringkasan izin & aplikasi target, serta riwayat buka kunci darurat.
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
    final tierColor = p.tierColor(tier);

    final sessionRatio = snap.sessionRatio(cfg).clamp(0.0, 1.0);
    final dailyRatio = snap.dailyRatio(cfg).clamp(0.0, 1.0);
    final sessionPct = (sessionRatio * 100).round();
    final dailyPct = (dailyRatio * 100).round();
    final toNextChallenge = state.remainingToChallenge;
    final remainingSession = (cfg.sessionLimit - snap.sessionCount).clamp(0, cfg.sessionLimit);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('ScrollStop'),
            const SizedBox(width: 10),
            TactileBadge(
              label: cfg.isEnabled ? 'AKTIF' : 'SIAGA',
              color: cfg.isEnabled ? p.calm : p.inkMuted,
              backgroundColor: cfg.isEnabled ? p.calmBg : p.recessed,
              dot: true,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Segarkan status',
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: () {
              HapticFeedback.selectionClick();
              state.refreshOnResume();
            },
          ),
          IconButton(
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.tune, size: 20),
            onPressed: () {
              HapticFeedback.selectionClick();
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
                accentStripColor: p.locked,
                child: Row(
                  children: [
                    const TierDynamicIcon(
                      tier: ScrollTier.locked,
                      progress: 1.0,
                      size: 40,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Status Terkunci (${snap.lockReason == 'daily' ? 'Harian' : 'Sesi'})',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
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
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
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
              const SizedBox(height: 16),
            ] else if (snap.pendingChallenge) ...[
              HairlineCard(
                backgroundColor: p.noticeBg,
                borderColor: p.notice.withValues(alpha: 0.45),
                accentStripColor: p.notice,
                child: Row(
                  children: [
                    TierDynamicIcon(
                      tier: ScrollTier.notice,
                      progress: state.currentProgress,
                      size: 40,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tantangan Kognitif Tertunda',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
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
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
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
              const SizedBox(height: 16),
            ],

            // Hero Instrument Card: Counter menonjol + Floating Badge + Progres
            HairlineCard(
              accentStripColor: tierColor,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      TierDynamicIcon(
                        tier: tier,
                        progress: state.currentProgress,
                        size: 52,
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
                                  ?.copyWith(color: tierColor),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Status: ${tier.label}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                      FloatingStatusBadge(
                        tier: tier,
                        progress: state.currentProgress,
                        sessionCount: snap.sessionCount,
                        sessionLimit: cfg.sessionLimit,
                        isLocked: snap.isLocked,
                        pendingChallenge: snap.pendingChallenge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.recessed,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.hairline),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'VIDEO SESI SAAT INI',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    '${snap.sessionCount}',
                                    style: TextStyle(
                                      fontSize: 38,
                                      height: 1.0,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -1.2,
                                      color: p.inkPrimary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '/ ${cfg.sessionLimit}',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      color: p.inkSecondary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'SISA KUOTA',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$remainingSession video',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: tierColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Meter Sesi
                  _QuotaBar(
                    label: 'Progres Sesi',
                    count: snap.sessionCount,
                    limit: cfg.sessionLimit,
                    percent: sessionPct,
                    ratio: sessionRatio,
                    color: p.tierColor(
                      ScrollTier.fromRatio(sessionRatio, isLocked: snap.isLocked),
                    ),
                  ),
                  const SizedBox(height: 14),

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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'CHECKPOINT KOGNITIF',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      Text(
                        toNextChallenge == 0 && snap.pendingChallenge
                            ? 'Aktif sekarang'
                            : '$toNextChallenge video lagi (tiap ${cfg.challengeInterval})',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.notice,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: snap.challengeCycleProgress(cfg),
                      minHeight: 6,
                      backgroundColor: p.recessed,
                      color: p.notice,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Kontrol Cepat: Toggle Pantauan, Simulasi Scroll, dan Uji Kuis
            HairlineCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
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
                          HapticFeedback.selectionClick();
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
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: (snap.isLocked || snap.pendingChallenge)
                              ? null
                              : () {
                                  HapticFeedback.lightImpact();
                                  state.simulateScroll(count: 1);
                                },
                          icon: const Icon(Icons.add_circle_outline, size: 18),
                          label: const Text('+1 Simulasi Scroll'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          state.triggerManualChallenge();
                          ChallengeScreen.showAsModal(
                            context,
                            state: state,
                            engine: engine,
                          );
                        },
                        child: const Text('Uji Kuis'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Ringkasan Status Layanan & Aplikasi Target
            Text(
              'STATUS LAYANAN & TARGET',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 8),
            HairlineCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PermissionRow(
                    title: 'AccessibilityService',
                    subtitle: 'Deteksi perpindahan video & aksi kembali ke beranda',
                    granted: perms.accessibility,
                    onRequest: () {
                      HapticFeedback.selectionClick();
                      state.requestAccessibilityPermission();
                    },
                  ),
                  const Divider(),
                  _PermissionRow(
                    title: 'Overlay Mengambang',
                    subtitle: 'Tampilkan floating pill & blokir layar penuh',
                    granted: perms.overlay,
                    onRequest: () {
                      HapticFeedback.selectionClick();
                      state.requestOverlayPermission();
                    },
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Aplikasi Target Dipantau',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${cfg.targetPackages.length} paket',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: cfg.targetPackages.map((pkg) {
                            final label = _friendlyPackageLabel(pkg);
                            return TactileBadge(
                              label: label,
                              color: p.inkSecondary,
                              backgroundColor: p.recessed,
                            );
                          }).toList(),
                        ),
                      ],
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

  String _friendlyPackageLabel(String pkg) {
    for (final preset in TargetAppPreset.defaults) {
      if (preset.packageName == pkg) {
        return '${preset.displayName} (${preset.feedType})';
      }
    }
    return pkg;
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
            TactileBadge(
              label: 'Aktif',
              color: p.calm,
              backgroundColor: p.calmBg,
              dot: true,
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
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: p.inkPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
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
