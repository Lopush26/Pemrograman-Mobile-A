import 'package:flutter/material.dart';

import '../models/scroll_models.dart';
import '../state/scroll_controller_state.dart';
import '../theme/app_theme.dart';

/// Layar pengaturan kuota, interval tantangan kognitif, daftar paket target,
/// reset manual counter, serta panduan izin OEM & optimasi baterai.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.state,
  });

  final ScrollControllerState state;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _pkgController = TextEditingController();

  @override
  void dispose() {
    _pkgController.dispose();
    super.dispose();
  }

  void _addCustomPackage() {
    final pkg = _pkgController.text.trim();
    if (pkg.isEmpty || !pkg.contains('.')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan package name valid, misal: com.reddit.frontpage'),
        ),
      );
      return;
    }
    widget.state.addTargetPackage(pkg);
    _pkgController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);

    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        final cfg = widget.state.config;
        final snap = widget.state.snapshot;
        final presetMap = {
          for (final item in TargetAppPreset.defaults) item.packageName: item,
        };

        return Scaffold(
          appBar: AppBar(
            title: const Text('Pengaturan Instrumen'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'KUOTA & CHECKPOINT',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: 10),
                HairlineCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _StepperRow(
                        title: 'Batas Sesi',
                        subtitle: 'Jumlah video maksimal per sesi',
                        value: cfg.sessionLimit,
                        step: 5,
                        min: 5,
                        max: 200,
                        onChanged: (v) => widget.state.updateLimits(sessionLimit: v),
                      ),
                      const Divider(),
                      _StepperRow(
                        title: 'Batas Harian',
                        subtitle: 'Total kuota video dalam 1 hari kalender',
                        value: cfg.dailyLimit,
                        step: 10,
                        min: 10,
                        max: 500,
                        onChanged: (v) => widget.state.updateLimits(dailyLimit: v),
                      ),
                      const Divider(),
                      _StepperRow(
                        title: 'Interval Tantangan',
                        subtitle: 'Picu soal kognitif tiap kelipatan N video',
                        value: cfg.challengeInterval,
                        step: 5,
                        min: 5,
                        max: 100,
                        onChanged: (v) =>
                            widget.state.updateLimits(challengeInterval: v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'APLIKASI TARGET SHORT-FORM',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: 10),
                HairlineCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ...TargetAppPreset.defaults.map((preset) {
                        final active =
                            cfg.targetPackages.contains(preset.packageName);
                        return SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          value: active,
                          title: Text(
                            '${preset.displayName} (${preset.feedType})',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            preset.packageName,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          onChanged: (val) {
                            if (val) {
                              widget.state.addTargetPackage(preset.packageName);
                            } else {
                              widget.state.removeTargetPackage(preset.packageName);
                            }
                          },
                        );
                      }),
                      if (cfg.targetPackages
                          .any((pkg) => !presetMap.containsKey(pkg))) ...[
                        const Divider(),
                        const SizedBox(height: 10),
                        Text(
                          'PAKET KUSTOM',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        const SizedBox(height: 6),
                        ...cfg.targetPackages
                            .where((pkg) => !presetMap.containsKey(pkg))
                            .map(
                              (pkg) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(pkg),
                                trailing: IconButton(
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: p.locked,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      widget.state.removeTargetPackage(pkg),
                                ),
                              ),
                            ),
                      ],
                      const Divider(),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _pkgController,
                              decoration: const InputDecoration(
                                labelText: 'Tambah package name manual',
                                hintText: 'com.reddit.frontpage',
                              ),
                              onSubmitted: (_) => _addCustomPackage(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          FilledButton(
                            onPressed: _addCustomPackage,
                            child: const Text('Tambah'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'KONTROL COUNTER MANUAL',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: 10),
                HairlineCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Hitungan aktif: Sesi ${snap.sessionCount} • Harian ${snap.dailyCount} (${snap.dateKey})',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  widget.state.resetCounters(includeDaily: false),
                              child: const Text('Reset Sesi'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  widget.state.resetCounters(includeDaily: true),
                              child: const Text('Reset Sesi & Harian'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'PANDUAN IZIN OEM & BATERAI',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: 10),
                HairlineCard(
                  backgroundColor: p.recessed,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _OemGuideItem(
                        vendor: 'Android 13+ (Restricted Settings)',
                        detail:
                            'Jika tombol Accessibility tidak bisa diaktifkan: buka Info Aplikasi ScrollStop → menu tiga titik kanan atas → Izinkan Pengaturan Terbatas (Allow restricted settings).',
                      ),
                      const SizedBox(height: 12),
                      _OemGuideItem(
                        vendor: 'Xiaomi / HyperOS / MIUI',
                        detail:
                            'Aktifkan Autostart, set Penghemat Baterai ke "Tidak ada pembatasan", dan izinkan "Tampilkan jendela pop-up saat berjalan di latar belakang".',
                      ),
                      const SizedBox(height: 12),
                      _OemGuideItem(
                        vendor: 'Samsung OneUI / Oppo / Vivo',
                        detail:
                            'Keluarkan ScrollStop dari daftar aplikasi tidur (Sleeping Apps) dan atur penggunaan baterai ke Unrestricted agar AccessibilityService tetap aktif.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.step,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final int value;
  final int step;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            decoration: BoxDecoration(
              color: p.recessed,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: p.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: value - step >= min
                      ? () => onChanged(value - step)
                      : null,
                  icon: const Icon(Icons.remove, size: 18),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    '$value',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: p.inkPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: value + step <= max
                      ? () => onChanged(value + step)
                      : null,
                  icon: const Icon(Icons.add, size: 18),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OemGuideItem extends StatelessWidget {
  const _OemGuideItem({
    required this.vendor,
    required this.detail,
  });

  final String vendor;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          vendor,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 3),
        Text(detail, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
