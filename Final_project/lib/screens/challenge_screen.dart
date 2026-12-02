import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/scroll_models.dart';
import '../services/challenge_engine.dart';
import '../state/scroll_controller_state.dart';
import '../theme/app_theme.dart';
import '../widgets/tier_dynamic_icon.dart';

/// Layar checkpoint tantangan kognitif yang muncul tiap kelipatan N video.
/// Dilengkapi keypad angka nyaman untuk jempol, umpan balik animasi ringan,
/// haptic feedback, dan cooldown penalti bertingkat saat jawaban keliru.
class ChallengeScreen extends StatefulWidget {
  const ChallengeScreen({
    super.key,
    required this.state,
    required this.engine,
    this.isModal = false,
  });

  final ScrollControllerState state;
  final ChallengeEngine engine;
  final bool isModal;

  static Future<void> showAsModal(
    BuildContext context, {
    required ScrollControllerState state,
    required ChallengeEngine engine,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.paletteOf(context).canvas,
      builder: (_) => ChallengeScreen(
        state: state,
        engine: engine,
        isModal: true,
      ),
    );
  }

  @override
  State<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends State<ChallengeScreen> {
  String _answerText = '';
  late ChallengeQuestion _question;

  int _wrongAttempts = 0;
  int _cooldownRemaining = 0;
  bool _showHint = false;
  bool _isSolved = false;
  String? _feedbackMessage;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    _question = widget.state.activeChallenge ??
        widget.engine.generateCheckpointChallenge();
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _onKeyTap(String key) {
    if (_cooldownRemaining > 0 || _isSolved) return;
    HapticFeedback.lightImpact();

    setState(() {
      if (key == 'DEL') {
        if (_answerText.isNotEmpty) {
          _answerText = _answerText.substring(0, _answerText.length - 1);
        }
      } else if (key == '-') {
        if (_answerText.startsWith('-')) {
          _answerText = _answerText.substring(1);
        } else if (_answerText.isEmpty) {
          _answerText = '-';
        }
      } else if (_answerText.length < 6) {
        _answerText += key;
      }
    });
  }

  void _submitAnswer() {
    if (_cooldownRemaining > 0 || _isSolved || _answerText.isEmpty) return;

    if (widget.engine.validateAnswer(_question, _answerText)) {
      HapticFeedback.mediumImpact();
      setState(() {
        _isSolved = true;
        _feedbackMessage = 'Jawaban tepat. Akses sesi siap dilanjutkan.';
      });
      return;
    }

    HapticFeedback.heavyImpact();
    _wrongAttempts += 1;
    final penalty = widget.engine.cooldownSecondsForAttempt(_wrongAttempts);
    _startCooldown(penalty);
    setState(() {
      _answerText = '';
      _feedbackMessage =
          'Jawaban belum tepat. Tunggu $penalty detik sebelum mencoba ulang.';
    });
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

  Future<void> _completeAndContinue() async {
    HapticFeedback.selectionClick();
    await widget.state.completeChallenge();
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
    final tier = widget.state.currentTier;

    final body = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, widget.isModal ? 16 : 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TierDynamicIcon(
                tier: tier,
                progress: widget.state.currentProgress,
                size: 42,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FOCUS CHECKPOINT • KELIPATAN ${cfg.challengeInterval}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: p.notice,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Verifikasi Kesadaran',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              TactileBadge(
                label: '${snap.sessionCount}/${cfg.sessionLimit}',
                color: p.inkPrimary,
                backgroundColor: p.recessed,
              ),
            ],
          ),
          const SizedBox(height: 18),
          HairlineCard(
            accentStripColor: _isSolved ? p.calm : p.notice,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _question.category.label,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: 10),
                Text(
                  _question.prompt,
                  style: TextStyle(
                    fontSize: 24,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                    color: p.inkPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 16),
                if (_showHint)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: p.recessed,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: p.hairline),
                    ),
                    child: Text(
                      'Petunjuk: ${_question.hint}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),

                // Kotak tampilan jawaban dengan transisi halus
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: _isSolved ? p.calmBg : p.recessed,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _isSolved
                          ? p.calm
                          : (_cooldownRemaining > 0 ? p.locked : p.hairlineStrong),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'JAWABAN',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      Text(
                        _answerText.isEmpty ? '—' : _answerText,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: _answerText.isEmpty ? p.inkMuted : p.inkPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),

                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _feedbackMessage == null
                      ? const SizedBox.shrink()
                      : Container(
                          key: ValueKey(_feedbackMessage),
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: _isSolved ? p.calmBg : p.lockedBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: (_isSolved ? p.calm : p.locked)
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            _feedbackMessage!,
                            style: TextStyle(
                              fontSize: 13,
                              color: _isSolved ? p.calm : p.locked,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (!_isSolved) ...[
            // Keypad angka nyaman untuk jempol
            _NumericKeypad(
              enabled: _cooldownRemaining == 0,
              onKeyTap: _onKeyTap,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: (_cooldownRemaining > 0 || _answerText.isEmpty)
                  ? null
                  : _submitAnswer,
              child: Text(
                _cooldownRemaining > 0
                    ? 'Tunggu ${_cooldownRemaining.toString().padLeft(2, '0')} dtk'
                    : 'Verifikasi Jawaban',
                style: const TextStyle(
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _showHint = !_showHint);
                    },
                    child: Text(_showHint ? 'Tutup Petunjuk' : 'Petunjuk'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      widget.state.goHome();
                    },
                    child: const Text('Keluar ke Beranda'),
                  ),
                ),
              ],
            ),
          ] else ...[
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.calm,
                foregroundColor: p.surface,
              ),
              onPressed: _completeAndContinue,
              child: const Text('Lanjutkan Sesi'),
            ),
          ],
        ],
      ),
    );

    if (widget.isModal) {
      return PopScope(canPop: false, child: body);
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Focus Checkpoint'),
        ),
        body: SafeArea(child: body),
      ),
    );
  }
}

class _NumericKeypad extends StatelessWidget {
  const _NumericKeypad({
    required this.enabled,
    required this.onKeyTap,
  });

  final bool enabled;
  final ValueChanged<String> onKeyTap;

  static const List<List<String>> _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['-', '0', 'DEL'],
  ];

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);

    return HairlineCard(
      padding: const EdgeInsets.all(10),
      backgroundColor: p.recessed,
      child: Column(
        children: [
          for (int r = 0; r < _rows.length; r++) ...[
            if (r > 0) const SizedBox(height: 8),
            Row(
              children: [
                for (int c = 0; c < _rows[r].length; c++) ...[
                  if (c > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Material(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: enabled ? () => onKeyTap(_rows[r][c]) : null,
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: p.hairline),
                          ),
                          child: _rows[r][c] == 'DEL'
                              ? Icon(
                                  Icons.backspace_outlined,
                                  size: 19,
                                  color: enabled ? p.inkPrimary : p.inkMuted,
                                )
                              : Text(
                                  _rows[r][c],
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w600,
                                    color: enabled ? p.inkPrimary : p.inkMuted,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
