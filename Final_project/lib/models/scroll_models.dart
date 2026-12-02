import 'dart:math';

/// Empat tingkat status semantik yang konsisten di seluruh aplikasi dan overlay.
enum ScrollTier {
  calm,
  notice,
  strain,
  locked;

  String get key => name;

  String get label {
    switch (this) {
      case ScrollTier.calm:
        return 'Tenang';
      case ScrollTier.notice:
        return 'Waspada';
      case ScrollTier.strain:
        return 'Kritis';
      case ScrollTier.locked:
        return 'Terkunci';
    }
  }

  String get code {
    switch (this) {
      case ScrollTier.calm:
        return 'TIER 0 • CALM';
      case ScrollTier.notice:
        return 'TIER 1 • NOTICE';
      case ScrollTier.strain:
        return 'TIER 2 • STRAIN';
      case ScrollTier.locked:
        return 'TIER 3 • LOCKED';
    }
  }

  static ScrollTier fromRatio(double ratio, {bool isLocked = false}) {
    if (isLocked || ratio >= 1.0) return ScrollTier.locked;
    if (ratio >= 0.75) return ScrollTier.strain;
    if (ratio >= 0.40) return ScrollTier.notice;
    return ScrollTier.calm;
  }

  static ScrollTier fromKey(String? raw) {
    switch (raw) {
      case 'notice':
        return ScrollTier.notice;
      case 'strain':
        return ScrollTier.strain;
      case 'locked':
        return ScrollTier.locked;
      default:
        return ScrollTier.calm;
    }
  }
}

/// Paket aplikasi preset populer untuk feed video pendek.
class TargetAppPreset {
  const TargetAppPreset({
    required this.packageName,
    required this.displayName,
    required this.feedType,
  });

  final String packageName;
  final String displayName;
  final String feedType;

  static const List<TargetAppPreset> defaults = [
    TargetAppPreset(
      packageName: 'com.instagram.android',
      displayName: 'Instagram',
      feedType: 'Reels',
    ),
    TargetAppPreset(
      packageName: 'com.zhiliaoapp.musically',
      displayName: 'TikTok',
      feedType: 'For You',
    ),
    TargetAppPreset(
      packageName: 'com.ss.android.ugc.trill',
      displayName: 'TikTok (Asia)',
      feedType: 'For You',
    ),
    TargetAppPreset(
      packageName: 'com.google.android.youtube',
      displayName: 'YouTube',
      feedType: 'Shorts',
    ),
    TargetAppPreset(
      packageName: 'com.facebook.katana',
      displayName: 'Facebook',
      feedType: 'Reels',
    ),
  ];
}

/// Konfigurasi pemantauan ScrollStop yang disinkronkan antara Flutter dan Kotlin.
class ScrollConfig {
  const ScrollConfig({
    this.isEnabled = false,
    this.sessionLimit = 30,
    this.dailyLimit = 90,
    this.challengeInterval = 20,
    this.targetPackages = const [
      'com.instagram.android',
      'com.zhiliaoapp.musically',
      'com.ss.android.ugc.trill',
      'com.google.android.youtube',
    ],
  });

  final bool isEnabled;
  final int sessionLimit;
  final int dailyLimit;
  final int challengeInterval;
  final List<String> targetPackages;

  ScrollConfig copyWith({
    bool? isEnabled,
    int? sessionLimit,
    int? dailyLimit,
    int? challengeInterval,
    List<String>? targetPackages,
  }) {
    return ScrollConfig(
      isEnabled: isEnabled ?? this.isEnabled,
      sessionLimit: max(1, sessionLimit ?? this.sessionLimit),
      dailyLimit: max(1, dailyLimit ?? this.dailyLimit),
      challengeInterval: max(1, challengeInterval ?? this.challengeInterval),
      targetPackages: targetPackages ?? List<String>.from(this.targetPackages),
    );
  }

  Map<String, dynamic> toJson() => {
        'isEnabled': isEnabled,
        'sessionLimit': sessionLimit,
        'dailyLimit': dailyLimit,
        'challengeInterval': challengeInterval,
        'targetPackages': targetPackages,
      };

  factory ScrollConfig.fromJson(Map<String, dynamic> json) {
    final rawPkgs = (json['targetPackages'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const [
          'com.instagram.android',
          'com.zhiliaoapp.musically',
          'com.ss.android.ugc.trill',
          'com.google.android.youtube',
        ];
    return ScrollConfig(
      isEnabled: json['isEnabled'] as bool? ?? false,
      sessionLimit: max(1, (json['sessionLimit'] as num?)?.toInt() ?? 30),
      dailyLimit: max(1, (json['dailyLimit'] as num?)?.toInt() ?? 90),
      challengeInterval: max(1, (json['challengeInterval'] as num?)?.toInt() ?? 20),
      targetPackages: rawPkgs,
    );
  }
}

/// Snapshot kondisi hitungan sesi, harian, serta status jeda atau kunci.
class ScrollStateSnapshot {
  const ScrollStateSnapshot({
    this.sessionCount = 0,
    this.dailyCount = 0,
    this.isLocked = false,
    this.lockReason,
    this.pendingChallenge = false,
    this.lastPackageName,
    required this.dateKey,
  });

  final int sessionCount;
  final int dailyCount;
  final bool isLocked;
  final String? lockReason;
  final bool pendingChallenge;
  final String? lastPackageName;
  final String dateKey;

  double sessionRatio(ScrollConfig config) =>
      (sessionCount / max(1, config.sessionLimit)).clamp(0.0, 1.5);

  double dailyRatio(ScrollConfig config) =>
      (dailyCount / max(1, config.dailyLimit)).clamp(0.0, 1.5);

  double dominantRatio(ScrollConfig config) =>
      max(sessionRatio(config), dailyRatio(config)).clamp(0.0, 1.0);

  ScrollTier tierFor(ScrollConfig config) =>
      ScrollTier.fromRatio(dominantRatio(config), isLocked: isLocked);

  int videosUntilNextChallenge(ScrollConfig config) {
    final interval = max(1, config.challengeInterval);
    final mod = sessionCount % interval;
    return mod == 0 && sessionCount > 0 ? 0 : interval - mod;
  }

  double challengeCycleProgress(ScrollConfig config) {
    final interval = max(1, config.challengeInterval);
    if (sessionCount == 0) return 0.0;
    final mod = sessionCount % interval;
    return mod == 0 ? 1.0 : mod / interval;
  }

  ScrollStateSnapshot copyWith({
    int? sessionCount,
    int? dailyCount,
    bool? isLocked,
    String? lockReason,
    bool clearLockReason = false,
    bool? pendingChallenge,
    String? lastPackageName,
    String? dateKey,
  }) {
    return ScrollStateSnapshot(
      sessionCount: max(0, sessionCount ?? this.sessionCount),
      dailyCount: max(0, dailyCount ?? this.dailyCount),
      isLocked: isLocked ?? this.isLocked,
      lockReason: clearLockReason ? null : (lockReason ?? this.lockReason),
      pendingChallenge: pendingChallenge ?? this.pendingChallenge,
      lastPackageName: lastPackageName ?? this.lastPackageName,
      dateKey: dateKey ?? this.dateKey,
    );
  }

  Map<String, dynamic> toJson() => {
        'sessionCount': sessionCount,
        'dailyCount': dailyCount,
        'isLocked': isLocked,
        'lockReason': lockReason,
        'pendingChallenge': pendingChallenge,
        'lastPackageName': lastPackageName,
        'dateKey': dateKey,
      };

  factory ScrollStateSnapshot.fromJson(
    Map<String, dynamic> json, {
    required String fallbackDateKey,
  }) {
    return ScrollStateSnapshot(
      sessionCount: max(0, (json['sessionCount'] as num?)?.toInt() ?? 0),
      dailyCount: max(0, (json['dailyCount'] as num?)?.toInt() ?? 0),
      isLocked: json['isLocked'] as bool? ?? false,
      lockReason: json['lockReason'] as String?,
      pendingChallenge: json['pendingChallenge'] as bool? ?? false,
      lastPackageName: json['lastPackageName'] as String?,
      dateKey: (json['dateKey'] as String?) ?? fallbackDateKey,
    );
  }
}

enum ChallengeCategory {
  arithmetic,
  percentageOrFraction,
  linearEquation,
  numberSeries,
  microRecall;

  String get label {
    switch (this) {
      case ChallengeCategory.arithmetic:
        return 'ARITMETIKA BERTINGKAT';
      case ChallengeCategory.percentageOrFraction:
        return 'PERSENTASE & PECAHAN';
      case ChallengeCategory.linearEquation:
        return 'PERSAMAAN LINEAR';
      case ChallengeCategory.numberSeries:
        return 'DERET ANGKA';
      case ChallengeCategory.microRecall:
        return 'KOGNISI & FOKUS';
    }
  }
}

/// Soal tantangan kognitif beserta kunci jawaban numerik tervalidasi.
class ChallengeQuestion {
  const ChallengeQuestion({
    required this.id,
    required this.category,
    required this.prompt,
    required this.hint,
    required this.expectedAnswer,
    this.isEmergency = false,
  });

  final String id;
  final ChallengeCategory category;
  final String prompt;
  final String hint;
  final int expectedAnswer;
  final bool isEmergency;
}

/// Catatan riwayat emergency unlock yang tersimpan persisten.
class UnlockLogEntry {
  const UnlockLogEntry({
    required this.timestampIso,
    required this.reason,
    required this.scope,
    required this.sessionCount,
    required this.dailyCount,
  });

  final String timestampIso;
  final String reason;
  final String scope;
  final int sessionCount;
  final int dailyCount;

  DateTime? get timestamp => DateTime.tryParse(timestampIso);

  Map<String, dynamic> toJson() => {
        'timestampIso': timestampIso,
        'reason': reason,
        'scope': scope,
        'sessionCount': sessionCount,
        'dailyCount': dailyCount,
      };

  factory UnlockLogEntry.fromJson(Map<String, dynamic> json) {
    return UnlockLogEntry(
      timestampIso: json['timestampIso'] as String? ?? DateTime.now().toIso8601String(),
      reason: json['reason'] as String? ?? 'Tanpa keterangan',
      scope: json['scope'] as String? ?? 'session',
      sessionCount: (json['sessionCount'] as num?)?.toInt() ?? 0,
      dailyCount: (json['dailyCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Status izin sistem Android (AccessibilityService & Overlay).
class PermissionStatus {
  const PermissionStatus({
    this.accessibility = false,
    this.overlay = false,
  });

  final bool accessibility;
  final bool overlay;

  bool get allGranted => accessibility && overlay;

  factory PermissionStatus.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return const PermissionStatus();
    return PermissionStatus(
      accessibility: map['accessibility'] as bool? ?? false,
      overlay: map['overlay'] as bool? ?? false,
    );
  }
}

/// Event terstruktur dari Android Native melalui EventChannel.
class NativeEvent {
  const NativeEvent({
    required this.eventType,
    this.sessionCount,
    this.dailyCount,
    this.tier,
    this.packageName,
    this.scope,
    this.action,
  });

  final String eventType;
  final int? sessionCount;
  final int? dailyCount;
  final ScrollTier? tier;
  final String? packageName;
  final String? scope;
  final String? action;

  static NativeEvent? tryParse(dynamic raw) {
    if (raw is! Map) return null;
    final eventType = raw['event']?.toString();
    if (eventType == null || eventType.isEmpty) return null;

    return NativeEvent(
      eventType: eventType,
      sessionCount: (raw['sessionCount'] as num?)?.toInt(),
      dailyCount: (raw['dailyCount'] as num?)?.toInt(),
      tier: raw['tier'] != null ? ScrollTier.fromKey(raw['tier'].toString()) : null,
      packageName: raw['packageName']?.toString(),
      scope: raw['scope']?.toString(),
      action: raw['action']?.toString(),
    );
  }
}
