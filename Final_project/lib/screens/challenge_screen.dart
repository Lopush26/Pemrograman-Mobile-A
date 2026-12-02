import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/scroll_models.dart';
import '../services/challenge_engine.dart';
import '../state/scroll_controller_state.dart';
import '../theme/app_theme.dart';
import '../widgets/tier_dynamic_icon.dart';

/// Layar checkpoint tantangan kognitif yang muncul tiap kelipatan N video.
/// Menyediakan validasi jawaban, cooldown penalti bertingkat saat salah,
/// dan tombol lanjut setelah jawaban benar.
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
  final TextEditingController _answerController = TextEditingController();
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
    _answerController.dispose();
    super.dispose();
  }

  void _submitAnswer() {
    if (_cooldownRemaining > 0 || _isSolved) return;

    final input = _answerController.text;
    if (widget.engine.validateAnswer(_question, input)) {
      setState(() {
        _isSolved = true;
        _feedbackMessage = 'Jawaban tepat. Akses sesi siap dilanjutkan.';
      });
      return;
    }

    _wrongAttempts += 1;
    final penalty = widget.engine.cooldownSecondsForAttempt(_wrongAttempts);
    _startCooldown(penalty);
    setState(() {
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
      padding: EdgeInsets.fromLTRB(
        20,
        widget.isModal ? 16 : 24,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TierDynamicIcon(
                tier: tier,
                progress: widget.state.currentProgress,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'JEDA KOGNITIF • KELIPATAN ${cfg.challengeInterval}',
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: p.recessed,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: p.hairline),
                ),
                child: Text(
                  '${snap.sessionCount}/${cfg.sessionLimit}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.inkPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          HairlineCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _question.category.label,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  _question.prompt,
                  style: TextStyle(
                    fontSize: 22,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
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
                TextField(
                  controller: _answerController,
                  enabled: !_isSolved && _cooldownRemaining == 0,
                  keyboardType: const TextInputType.numberWithOptions(signed: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[-0-9]')),
                  ],
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: p.inkPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Masukkan jawaban angka',
                    hintText: 'Contoh: 24',
                  ),
                  onSubmitted: (_) => _submitAnswer(),
                ),
                if (_feedbackMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: _isSolved ? p.calmBg : p.lockedBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: (_isSolved ? p.calm : p.locked).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      _feedbackMessage!,
                      style: TextStyle(
                        fontSize: 13,
                        color: _isSolved ? p.calm : p.locked,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (!_isSolved) ...[
            FilledButton(
              onPressed: _cooldownRemaining > 0 ? null : _submitAnswer,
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
                    onPressed: () => setState(() => _showHint = !_showHint),
                    child: Text(_showHint ? 'Sembunyikan Petunjuk' : 'Petunjuk'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.state.goHome,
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
      return PopScope(
        canPop: false,
        child: body,
      );
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Checkpoint Kognitif'),
        ),
        body: SafeArea(child: body),
      ),
    );
  }
}
