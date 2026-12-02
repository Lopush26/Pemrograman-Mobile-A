import 'dart:math';

import '../models/scroll_models.dart';

/// Menghasilkan tantangan kognitif acak yang tervalidasi (matematika bertingkat,
/// persentase/pecahan, persamaan linear, deret angka, dan micro-recall/logika)
/// serta menghitung penalti cooldown ketika jawaban keliru.
class ChallengeEngine {
  ChallengeEngine({Random? random}) : _random = random ?? Random();

  final Random _random;
  int _counter = 0;

  static const List<_RecallPromptSpec> _recallSpecs = [
    _RecallPromptSpec(
      word: 'KONSENTRASI',
      question: 'Hitung jumlah huruf vokal (A, I, U, E, O) pada kata:\nKONSENTRASI',
      hint: 'Periksa huruf O, E, A, I satu per satu.',
      answer: 4,
    ),
    _RecallPromptSpec(
      word: 'KESADARAN',
      question: 'Hitung jumlah huruf konsonan pada kata:\nKESADARAN',
      hint: 'Total 9 huruf dikurangi huruf vokal.',
      answer: 5,
    ),
    _RecallPromptSpec(
      word: 'DISIPLIN',
      question: 'Berapa jumlah huruf I pada kata:\nDISIPLIN',
      hint: 'Hitung kemunculan huruf I secara teliti.',
      answer: 3,
    ),
    _RecallPromptSpec(
      word: 'PERHATIAN',
      question: 'Hitung jumlah huruf vokal (A, I, U, E, O) pada kata:\nPERHATIAN',
      hint: 'Periksa huruf E, A, I, A.',
      answer: 4,
    ),
  ];

  /// Menghasilkan soal acak untuk checkpoint kelipatan N video.
  ChallengeQuestion generateCheckpointChallenge({int? seedIndex}) {
    final categories = ChallengeCategory.values;
    final category = seedIndex != null
        ? categories[seedIndex % categories.length]
        : categories[_random.nextInt(categories.length)];

    return _buildQuestion(category, isEmergency: false);
  }

  /// Menghasilkan soal verifikasi lebih menantang untuk alur emergency unlock.
  ChallengeQuestion generateEmergencyChallenge() {
    final hardCategories = [
      ChallengeCategory.arithmetic,
      ChallengeCategory.linearEquation,
      ChallengeCategory.percentageOrFraction,
    ];
    final category = hardCategories[_random.nextInt(hardCategories.length)];
    return _buildQuestion(category, isEmergency: true);
  }

  ChallengeQuestion _buildQuestion(
    ChallengeCategory category, {
    required bool isEmergency,
  }) {
    _counter += 1;
    final id = 'chg_${DateTime.now().microsecondsSinceEpoch}_$_counter';

    switch (category) {
      case ChallengeCategory.arithmetic:
        return _generateArithmetic(id, isEmergency: isEmergency);
      case ChallengeCategory.percentageOrFraction:
        return _generatePercentageOrFraction(id, isEmergency: isEmergency);
      case ChallengeCategory.linearEquation:
        return _generateLinearEquation(id, isEmergency: isEmergency);
      case ChallengeCategory.numberSeries:
        return _generateNumberSeries(id, isEmergency: isEmergency);
      case ChallengeCategory.microRecall:
        return _generateMicroRecall(id, isEmergency: isEmergency);
    }
  }

  ChallengeQuestion _generateArithmetic(String id, {required bool isEmergency}) {
    final a = isEmergency ? (12 + _random.nextInt(9)) : (6 + _random.nextInt(8));
    final b = isEmergency ? (4 + _random.nextInt(6)) : (3 + _random.nextInt(6));
    final c = isEmergency ? (11 + _random.nextInt(18)) : (5 + _random.nextInt(14));
    final subtract = _random.nextBool();

    final product = a * b;
    final answer = subtract ? (product - c) : (product + c);
    final op = subtract ? '-' : '+';

    return ChallengeQuestion(
      id: id,
      category: ChallengeCategory.arithmetic,
      prompt: '($a × $b) $op $c = ?',
      hint: 'Selesaikan perkalian dalam kurung terlebih dahulu.',
      expectedAnswer: answer,
      isEmergency: isEmergency,
    );
  }

  ChallengeQuestion _generatePercentageOrFraction(String id, {required bool isEmergency}) {
    if (_random.nextBool()) {
      const percents = [15, 20, 25, 30, 40, 75];
      final pct = percents[_random.nextInt(percents.length)];
      final baseFactor = isEmergency ? (4 + _random.nextInt(7)) : (2 + _random.nextInt(5));
      final base = baseFactor * 20; // Selalu menghasilkan bilangan bulat tepat
      final answer = (pct * base) ~/ 100;

      return ChallengeQuestion(
        id: id,
        category: ChallengeCategory.percentageOrFraction,
        prompt: '$pct% dari $base = ?',
        hint: 'Kalikan $pct × $base lalu bagi 100.',
        expectedAnswer: answer,
        isEmergency: isEmergency,
      );
    } else {
      const fractions = [
        [2, 3],
        [3, 4],
        [2, 5],
        [3, 5],
        [5, 6],
      ];
      final pair = fractions[_random.nextInt(fractions.length)];
      final num = pair[0];
      final den = pair[1];
      final mult = isEmergency ? (6 + _random.nextInt(8)) : (3 + _random.nextInt(6));
      final total = den * mult;
      final answer = num * mult;

      return ChallengeQuestion(
        id: id,
        category: ChallengeCategory.percentageOrFraction,
        prompt: '$num/$den dari $total = ?',
        hint: 'Bagi $total dengan $den terlebih dahulu, lalu kalikan $num.',
        expectedAnswer: answer,
        isEmergency: isEmergency,
      );
    }
  }

  ChallengeQuestion _generateLinearEquation(String id, {required bool isEmergency}) {
    final x = isEmergency ? (4 + _random.nextInt(9)) : (2 + _random.nextInt(8));
    final coeff = isEmergency ? (4 + _random.nextInt(5)) : (2 + _random.nextInt(4));
    final offset = 3 + _random.nextInt(12);
    final add = _random.nextBool();
    final rhs = add ? (coeff * x + offset) : (coeff * x - offset);
    final sign = add ? '+' : '-';

    return ChallengeQuestion(
      id: id,
      category: ChallengeCategory.linearEquation,
      prompt: '${coeff}x $sign $offset = $rhs\nNilai x = ?',
      hint: 'Pindahkan konstanta ke sisi kanan lalu bagi dengan $coeff.',
      expectedAnswer: x,
      isEmergency: isEmergency,
    );
  }

  ChallengeQuestion _generateNumberSeries(String id, {required bool isEmergency}) {
    final start = 3 + _random.nextInt(9);
    if (_random.nextBool()) {
      // Deret aritmetika bertingkat: +step, +(step+d), ...
      final step = 3 + _random.nextInt(5);
      final accel = isEmergency ? (2 + _random.nextInt(2)) : 0;
      final n1 = start;
      final n2 = n1 + step;
      final n3 = n2 + step + accel;
      final n4 = n3 + step + (accel * 2);
      final answer = n4 + step + (accel * 3);

      return ChallengeQuestion(
        id: id,
        category: ChallengeCategory.numberSeries,
        prompt: 'Lanjutkan deret:\n$n1, $n2, $n3, $n4, ...',
        hint: accel == 0 ? 'Amati selisih tetap antar angka.' : 'Amati selisih yang bertambah teratur.',
        expectedAnswer: answer,
        isEmergency: isEmergency,
      );
    } else {
      // Deret pola ×2 + k
      final k = 1 + _random.nextInt(3);
      final n1 = start;
      final n2 = n1 * 2 - k;
      final n3 = n2 * 2 - k;
      final answer = n3 * 2 - k;

      return ChallengeQuestion(
        id: id,
        category: ChallengeCategory.numberSeries,
        prompt: 'Lanjutkan deret:\n$n1, $n2, $n3, ...',
        hint: 'Perhatikan pola perkalian 2 dengan pengurangan tetap.',
        expectedAnswer: answer,
        isEmergency: isEmergency,
      );
    }
  }

  ChallengeQuestion _generateMicroRecall(String id, {required bool isEmergency}) {
    if (_random.nextBool()) {
      final spec = _recallSpecs[_random.nextInt(_recallSpecs.length)];
      return ChallengeQuestion(
        id: id,
        category: ChallengeCategory.microRecall,
        prompt: spec.question,
        hint: spec.hint,
        expectedAnswer: spec.answer,
        isEmergency: isEmergency,
      );
    } else {
      // Recall penjumlahan digit kode fokus 4 angka
      final digits = List<int>.generate(4, (_) => 2 + _random.nextInt(8));
      final code = digits.join(' ');
      final sum = digits.reduce((a, b) => a + b);

      return ChallengeQuestion(
        id: id,
        category: ChallengeCategory.microRecall,
        prompt: 'Jumlahkan seluruh digit berikut:\n[ $code ]',
        hint: 'Tambahkan keempat angka secara berurutan.',
        expectedAnswer: sum,
        isEmergency: isEmergency,
      );
    }
  }

  /// Memvalidasi input angka dari pengguna secara aman.
  bool validateAnswer(ChallengeQuestion question, String rawInput) {
    final cleaned = rawInput.trim();
    if (cleaned.isEmpty) return false;
    final parsed = int.tryParse(cleaned);
    if (parsed == null) return false;
    return parsed == question.expectedAnswer;
  }

  /// Menghitung durasi cooldown penalti (detik) saat jawaban salah.
  int cooldownSecondsForAttempt(int wrongAttempts) {
    if (wrongAttempts <= 0) return 0;
    if (wrongAttempts == 1) return 5;
    if (wrongAttempts == 2) return 10;
    return 15;
  }
}

class _RecallPromptSpec {
  const _RecallPromptSpec({
    required this.word,
    required this.question,
    required this.hint,
    required this.answer,
  });

  final String word;
  final String question;
  final String hint;
  final int answer;
}
