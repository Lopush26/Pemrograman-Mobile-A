import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/scroll_models.dart';
import '../services/challenge_engine.dart';
import '../state/scroll_controller_state.dart';
import '../theme/app_theme.dart';
import '../widgets/tier_dynamic_icon.dart';

/// Layar blokir saat batas sesi atau batas harian tercapai.
/// Memberikan pembatas yang final, tenang, dan jelas dengan tombol keluar ke home screen
/// serta alur emergency unlock anti-impulsif yang tercatat ke riwayat.
class LockScreen extends StatefulWidget {
  const LockScreen({
    super.key,
    required this.state,
    required this.engine,
  });

  final ScrollControllerState state;
  final ChallengeEngine engine;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  static const int _holdRequiredMs = 5000;
  static const List<String> _presetReasons = [
    'Pekerjaan / Referensi',
    'Pesan Penting',
    'Riset / Belajar',
    'Lainnya',
  ];

  bool _showEmergencyFlow = false;
  String _selectedReason = _presetReasons.first;
  final TextEditingController _customReasonController = TextEditingController();

  bool _holdCompleted = false;
  int _holdElapsedMs = 0;
  Timer? _holdTimer;

  ChallengeQuestion? _verifyQuestion;
  final TextEditingController _verifyAnswerController = TextEditingController();
  int _wrongAttempts = 0;
  int _cooldownRemaining = 0;
  Timer? _cooldownTimer;
  String? _errorText;

  @override
  void dispose() {
    _holdTimer?.cancel();
    _cooldownTimer?.cancel();
    _customReasonController.dispose();
    _verifyAnswerController.dispose();
    super.dispose();
  }

  void _startHold() {
    if (_holdCompleted) return;
    HapticFeedback.selectionClick();
    _holdTimer?.cancel();
    _holdTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _holdElapsedMs = (_holdElapsedMs + 50).clamp(0, _holdRequiredMs);
        if (_holdElapsedMs >= _holdRequiredMs) {
          timer.cancel();
          _holdCompleted = true;
          _verifyQuestion = widget.engine.generateEmergencyChallenge();
          HapticFeedback.mediumImpact();
        }
      });
    });
  }

  void _cancelHold() {
    if (_holdCompleted) return;
    _holdTimer?.cancel();
    setState(() => _holdElapsedMs = 0);
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() => _cooldownRemaining = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownRemaining <= 1) {
        timer.cancel();
        setState(() => _cooldownRemaining = 0);
      } else {
        setState(() => _cooldownRemaining -= 1);
      }
    });
  }

  Future<void> _submitEmergencyUnlock() async {
    final question = _verifyQuestion;
    if (question == null || _cooldownRemaining > 0) return;

    if (!widget.engine.validateAnswer(question, _verifyAnswerController.text)) {
      HapticFeedback.heavyImpact();
      _wrongAttempts += 1;
      final penalty = widget.engine.cooldownSecondsForAttempt(_wrongAttempts);
      _startCooldown(penalty);
      setState(() {
        _errorText = 'Jawaban verifikasi salah. Tunggu $penalty detik.';
      });
      return;
    }

    HapticFeedback.mediumImpact();
    final custom = _customReasonController.text.trim();
    final finalReason = _selectedReason == 'Lainnya' && custom.isNotEmpty
        ? custom
        : _selectedReason;

    await widget.state.performEmergencyUnlock(finalReason);
    if (!mounted) return;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final snap = widget.state.snapshot;
    final cfg = widget.state.config;
    final isDaily = snap.lockReason == 'daily';
    final remainingHoldSec = ((_holdRequiredMs - _holdElapsedMs) / 1000).clamp(0.0, 5.0);
    final holdProgress = (_holdElapsedMs / _holdRequiredMs).clamp(0.0, 1.0);

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Akses Feed Dihentikan'),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HairlineCard(
                  backgroundColor: p.lockedBg,
                  borderColor: p.locked.withValues(alpha: 0.45),
                  accentStripColor: p.locked,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const TierDynamicIcon(
                            tier: ScrollTier.locked,
                            progress: 1.0,
                            size: 48,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isDaily
                                      ? 'TIER 3 • BATAS HARIAN'
                                      : 'TIER 3 • BATAS SESI',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(color: p.locked),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isDaily
                                      ? 'Kuota Harian Tercapai'
                                      : 'Kuota Sesi Tercapai',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricTile(
                              label: 'SESI SAAT INI',
                              value: '${snap.sessionCount} / ${cfg.sessionLimit}',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _MetricTile(
                              label: 'TOTAL HARIAN',
                              value: '${snap.dailyCount} / ${cfg.dailyLimit}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        isDaily
                            ? 'Batas harian telah terpenuhi. Kuota akan ter-reset otomatis pada pergantian hari kalender lokal.'
                            : 'Batas video per sesi telah tercapai. Hentikan sesi atau kembali ke layar utama perangkat.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: p.locked,
                    foregroundColor: p.surface,
                  ),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    widget.state.goHome();
                  },
                  icon: const Icon(Icons.home_outlined, size: 18),
                  label: const Text('Keluar ke Layar Utama'),
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 16),
                if (!_showEmergencyFlow)
                  OutlinedButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _showEmergencyFlow = true);
                    },
                    child: const Text('Buka Kunci Darurat (Tercatat di Riwayat)'),
                  )
                else
                  HairlineCard(
                    accentStripColor: p.strain,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EMERGENCY UNLOCK • ANTI-IMPULSIF',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: p.strain,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Langkah 1: Pilih Alasan',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _presetReasons.map((reason) {
                            final selected = _selectedReason == reason;
                            return ChoiceChip(
                              label: Text(reason),
                              selected: selected,
                              onSelected: _holdCompleted
                                  ? null
                                  : (_) {
                                      HapticFeedback.selectionClick();
                                      setState(() => _selectedReason = reason);
                                    },
                              side: BorderSide(
                                color: selected ? p.inkPrimary : p.hairline,
                              ),
                              backgroundColor: p.recessed,
                              selectedColor: p.inkPrimary,
                              labelStyle: TextStyle(
                                fontSize: 12.5,
                                color: selected ? p.surface : p.inkPrimary,
                              ),
                            );
                          }).toList(),
                        ),
                        if (_selectedReason == 'Lainnya') ...[
                          const SizedBox(height: 10),
                          TextField(
                            controller: _customReasonController,
                            enabled: !_holdCompleted,
                            decoration: const InputDecoration(
                              hintText: 'Tulis alasan singkat...',
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Text(
                          'Langkah 2: Tahan Tombol 5 Detik',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTapDown: (_) => _startHold(),
                          onTapUp: (_) => _cancelHold(),
                          onTapCancel: _cancelHold,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: _holdCompleted ? p.calmBg : p.recessed,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _holdCompleted ? p.calm : p.hairlineStrong,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  _holdCompleted
                                      ? 'Penahanan Terverifikasi (5.0 dtk)'
                                      : 'Tekan & Tahan (${remainingHoldSec.toStringAsFixed(1)} dtk)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: _holdCompleted ? p.calm : p.inkPrimary,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: holdProgress,
                                    minHeight: 6,
                                    backgroundColor: p.hairline,
                                    color: _holdCompleted ? p.calm : p.strain,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_holdCompleted && _verifyQuestion != null) ...[
                          const SizedBox(height: 18),
                          Text(
                            'Langkah 3: Verifikasi Kognitif',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: p.recessed,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: p.hairline),
                            ),
                            child: Text(
                              _verifyQuestion!.prompt,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: p.inkPrimary,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _verifyAnswerController,
                            enabled: _cooldownRemaining == 0,
                            keyboardType:
                                const TextInputType.numberWithOptions(signed: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'[-0-9]')),
                            ],
                            style: const TextStyle(
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Jawaban verifikasi',
                            ),
                          ),
                          if (_errorText != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _errorText!,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: p.locked,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _cooldownRemaining > 0
                                  ? null
                                  : _submitEmergencyUnlock,
                              child: Text(
                                _cooldownRemaining > 0
                                    ? 'Tunggu ${_cooldownRemaining.toString().padLeft(2, '0')} dtk'
                                    : 'Konfirmasi & Catat Buka Kunci',
                                style: const TextStyle(
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: p.inkPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
