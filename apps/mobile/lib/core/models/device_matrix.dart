import 'package:flutter/foundation.dart';

/// Plateforme matérielle et système d'exploitation cible.
enum DevicePlatform {
  android,
  ios,
  desktop,
  other;

  String toContractString() {
    switch (this) {
      case DevicePlatform.android:
        return 'ANDROID';
      case DevicePlatform.ios:
        return 'IOS';
      case DevicePlatform.desktop:
        return 'DESKTOP';
      case DevicePlatform.other:
        return 'OTHER';
    }
  }

  static DevicePlatform fromString(String val) {
    switch (val.toUpperCase()) {
      case 'ANDROID':
        return DevicePlatform.android;
      case 'IOS':
        return DevicePlatform.ios;
      case 'DESKTOP':
        return DevicePlatform.desktop;
      default:
        return DevicePlatform.other;
    }
  }
}

/// Niveaux de support de la matrice officielle des appareils (Ticket 4.7 / POC-1).
enum DeviceSupportTier {
  /// Tier 1 : Pleinement qualifié pour l'enregistrement officiel de 2h,
  /// background continu immunisé contre Doze/OOM, scellement SHA-256 garanti.
  tier1Supported,

  /// Tier 2 : Compatible avec limitations documentées (anciens OS supportés,
  /// gestion OEM agressive de la batterie, surveillance requise).
  tier2CompatibleDegraded,

  /// Non supporté : Versions d'OS obsolètes, absence de permissions audio,
  /// ou matériel incompatible sans garantie de persistance.
  unsupported;

  String toContractString() {
    switch (this) {
      case DeviceSupportTier.tier1Supported:
        return 'TIER_1_SUPPORTED';
      case DeviceSupportTier.tier2CompatibleDegraded:
        return 'TIER_2_COMPATIBLE_DEGRADED';
      case DeviceSupportTier.unsupported:
        return 'UNSUPPORTED';
    }
  }

  String get label {
    switch (this) {
      case DeviceSupportTier.tier1Supported:
        return 'Tier 1 (Pleinement Supporté)';
      case DeviceSupportTier.tier2CompatibleDegraded:
        return 'Tier 2 (Compatible Dégradé)';
      case DeviceSupportTier.unsupported:
        return 'Non Supporté';
    }
  }

  bool get isSupported =>
      this == DeviceSupportTier.tier1Supported ||
      this == DeviceSupportTier.tier2CompatibleDegraded;

  bool get isDegraded => this == DeviceSupportTier.tier2CompatibleDegraded;
}

/// Profil de capacités matérielles audio de l'appareil.
@immutable
class AudioHardwareProfile {
  final String codec;
  final int sampleRateHz;
  final int bitRate;
  final int channels;
  final bool hasHardwareEchoCancellation;
  final bool hasHardwareNoiseSuppression;
  final double maxContinuousRecordingHours;

  const AudioHardwareProfile({
    this.codec = 'AAC-LC',
    this.sampleRateHz = 44100,
    this.bitRate = 128000,
    this.channels = 1,
    this.hasHardwareEchoCancellation = true,
    this.hasHardwareNoiseSuppression = true,
    this.maxContinuousRecordingHours = 4.0,
  });

  /// Débit binaire en octets par seconde
  int get bytesPerSecond => (bitRate / 8).ceil();

  /// Estimation du volume requis pour une heure de captation (en octets)
  int get estimatedBytesPerHour => bytesPerSecond * 3600;

  /// Estimation du volume requis pour deux heures complètes de séance
  int get estimatedBytesFor2Hours => estimatedBytesPerHour * 2;

  /// Vérifie si le stockage libre permet d'assurer les 2h d'enregistrement continu
  /// avec une marge de sécurité pour la base SQLite et les métadonnées (50 Mo par défaut).
  bool canSustainTwoHours(
    int availableStorageBytes, {
    int safetyMarginBytes = 50 * 1024 * 1024,
  }) {
    return availableStorageBytes >= (estimatedBytesFor2Hours + safetyMarginBytes);
  }

  Map<String, dynamic> toJson() {
    return {
      'codec': codec,
      'sampleRateHz': sampleRateHz,
      'bitRate': bitRate,
      'channels': channels,
      'hasHardwareEchoCancellation': hasHardwareEchoCancellation,
      'hasHardwareNoiseSuppression': hasHardwareNoiseSuppression,
      'maxContinuousRecordingHours': maxContinuousRecordingHours,
      'estimatedBytesPerHour': estimatedBytesPerHour,
      'estimatedBytesFor2Hours': estimatedBytesFor2Hours,
    };
  }

  factory AudioHardwareProfile.fromJson(Map<String, dynamic> json) {
    return AudioHardwareProfile(
      codec: json['codec'] as String? ?? 'AAC-LC',
      sampleRateHz: json['sampleRateHz'] as int? ?? 44100,
      bitRate: json['bitRate'] as int? ?? 128000,
      channels: json['channels'] as int? ?? 1,
      hasHardwareEchoCancellation:
          json['hasHardwareEchoCancellation'] as bool? ?? true,
      hasHardwareNoiseSuppression:
          json['hasHardwareNoiseSuppression'] as bool? ?? true,
      maxContinuousRecordingHours:
          (json['maxContinuousRecordingHours'] as num?)?.toDouble() ?? 4.0,
    );
  }
}

/// Caractéristiques matérielles et système d'un appareil à évaluer dans la matrice.
@immutable
class DeviceProfile {
  final String deviceModel;
  final DevicePlatform platform;
  final int osVersion;
  final int? apiLevel;
  final int totalRamMb;
  final int freeRamMb;
  final AudioHardwareProfile audioProfile;
  final bool hasMicrophonePermission;
  final bool hasMicrophoneHardware;
  final bool isForegroundServiceAvailable;
  final bool isBackgroundAudioConfigured;

  const DeviceProfile({
    required this.deviceModel,
    required this.platform,
    required this.osVersion,
    this.apiLevel,
    required this.totalRamMb,
    required this.freeRamMb,
    this.audioProfile = const AudioHardwareProfile(),
    this.hasMicrophonePermission = true,
    this.hasMicrophoneHardware = true,
    this.isForegroundServiceAvailable = true,
    this.isBackgroundAudioConfigured = true,
  });

  // --- Profils Prédéfinis pour la Matrice de Test et de Référence ---

  /// Android Référence Tier 1 : Google Pixel 8 (Android 14, API 34)
  factory DeviceProfile.androidPixel8Tier1({
    int freeRamMb = 3500,
    bool hasMicrophonePermission = true,
  }) {
    return DeviceProfile(
      deviceModel: 'Google Pixel 8',
      platform: DevicePlatform.android,
      osVersion: 14,
      apiLevel: 34,
      totalRamMb: 8192,
      freeRamMb: freeRamMb,
      audioProfile: const AudioHardwareProfile(
        codec: 'AAC-LC',
        sampleRateHz: 44100,
        bitRate: 128000,
        channels: 1,
        hasHardwareEchoCancellation: true,
        hasHardwareNoiseSuppression: true,
        maxContinuousRecordingHours: 4.0,
      ),
      hasMicrophonePermission: hasMicrophonePermission,
      hasMicrophoneHardware: true,
      isForegroundServiceAvailable: true,
      isBackgroundAudioConfigured: true,
    );
  }

  /// Android Référence Tier 1 : Samsung Galaxy S24 (Android 15, API 35)
  factory DeviceProfile.androidGalaxyS24Tier1({
    int freeRamMb = 4000,
    bool hasMicrophonePermission = true,
  }) {
    return DeviceProfile(
      deviceModel: 'Samsung Galaxy S24',
      platform: DevicePlatform.android,
      osVersion: 15,
      apiLevel: 35,
      totalRamMb: 8192,
      freeRamMb: freeRamMb,
      audioProfile: const AudioHardwareProfile(
        codec: 'AAC-LC',
        sampleRateHz: 44100,
        bitRate: 128000,
        channels: 1,
        maxContinuousRecordingHours: 4.0,
      ),
      hasMicrophonePermission: hasMicrophonePermission,
      hasMicrophoneHardware: true,
      isForegroundServiceAvailable: true,
      isBackgroundAudioConfigured: true,
    );
  }

  /// iOS Référence Tier 1 : iPhone 15 Pro (iOS 17)
  factory DeviceProfile.iosIphone15Tier1({
    int freeRamMb = 3000,
    bool hasMicrophonePermission = true,
  }) {
    return DeviceProfile(
      deviceModel: 'Apple iPhone 15 Pro',
      platform: DevicePlatform.ios,
      osVersion: 17,
      totalRamMb: 8192,
      freeRamMb: freeRamMb,
      audioProfile: const AudioHardwareProfile(
        codec: 'AAC-LC',
        sampleRateHz: 44100,
        bitRate: 128000,
        channels: 1,
        maxContinuousRecordingHours: 4.0,
      ),
      hasMicrophonePermission: hasMicrophonePermission,
      hasMicrophoneHardware: true,
      isForegroundServiceAvailable: true,
      isBackgroundAudioConfigured: true,
    );
  }

  /// Android Tier 2 (Compatible Dégradé) : Samsung Galaxy S21 (Android 12, API 31)
  factory DeviceProfile.androidGalaxyS21Tier2({
    int freeRamMb = 1200,
    bool hasMicrophonePermission = true,
  }) {
    return DeviceProfile(
      deviceModel: 'Samsung Galaxy S21',
      platform: DevicePlatform.android,
      osVersion: 12,
      apiLevel: 31,
      totalRamMb: 6144,
      freeRamMb: freeRamMb,
      audioProfile: const AudioHardwareProfile(
        codec: 'AAC-LC',
        sampleRateHz: 44100,
        bitRate: 128000,
        channels: 1,
        maxContinuousRecordingHours: 2.5,
      ),
      hasMicrophonePermission: hasMicrophonePermission,
      hasMicrophoneHardware: true,
      isForegroundServiceAvailable: true,
      isBackgroundAudioConfigured: true,
    );
  }

  /// iOS Tier 2 (Compatible Dégradé) : iPhone 11 (iOS 16)
  factory DeviceProfile.iosIphone11Tier2({
    int freeRamMb = 900,
    bool hasMicrophonePermission = true,
  }) {
    return DeviceProfile(
      deviceModel: 'Apple iPhone 11',
      platform: DevicePlatform.ios,
      osVersion: 16,
      totalRamMb: 4096,
      freeRamMb: freeRamMb,
      audioProfile: const AudioHardwareProfile(
        codec: 'AAC-LC',
        sampleRateHz: 44100,
        bitRate: 128000,
        channels: 1,
        maxContinuousRecordingHours: 2.0,
      ),
      hasMicrophonePermission: hasMicrophonePermission,
      hasMicrophoneHardware: true,
      isForegroundServiceAvailable: true,
      isBackgroundAudioConfigured: true,
    );
  }

  /// Android Non Supporté : Android 10 (API 29)
  factory DeviceProfile.androidLegacyApi29Unsupported() {
    return const DeviceProfile(
      deviceModel: 'Legacy Android Phone',
      platform: DevicePlatform.android,
      osVersion: 10,
      apiLevel: 29,
      totalRamMb: 2048,
      freeRamMb: 400,
      audioProfile: AudioHardwareProfile(maxContinuousRecordingHours: 0.0),
      hasMicrophonePermission: true,
      hasMicrophoneHardware: true,
      isForegroundServiceAvailable: false,
      isBackgroundAudioConfigured: false,
    );
  }

  /// iOS Non Supporté : iOS 14 / iPhone 7
  factory DeviceProfile.ios14Unsupported() {
    return const DeviceProfile(
      deviceModel: 'Apple iPhone 7',
      platform: DevicePlatform.ios,
      osVersion: 14,
      totalRamMb: 2048,
      freeRamMb: 300,
      audioProfile: AudioHardwareProfile(maxContinuousRecordingHours: 0.0),
      hasMicrophonePermission: true,
      hasMicrophoneHardware: true,
      isForegroundServiceAvailable: false,
      isBackgroundAudioConfigured: false,
    );
  }

  /// Matériel sans microphone fonctionnel
  factory DeviceProfile.missingMicrophoneUnsupported() {
    return const DeviceProfile(
      deviceModel: 'Kiosk Without Microphone',
      platform: DevicePlatform.android,
      osVersion: 14,
      apiLevel: 34,
      totalRamMb: 4096,
      freeRamMb: 2000,
      hasMicrophonePermission: false,
      hasMicrophoneHardware: false,
    );
  }

  /// Permission microphone révoquée / refusée
  factory DeviceProfile.permissionDeniedUnsupported() {
    return const DeviceProfile(
      deviceModel: 'Google Pixel 8 (Permission Denied)',
      platform: DevicePlatform.android,
      osVersion: 14,
      apiLevel: 34,
      totalRamMb: 8192,
      freeRamMb: 4000,
      hasMicrophonePermission: false,
      hasMicrophoneHardware: true,
    );
  }

  /// Environnement Desktop non qualifié pour captation physique
  factory DeviceProfile.desktopUnsupported() {
    return const DeviceProfile(
      deviceModel: 'Workstation Workstation-PC',
      platform: DevicePlatform.desktop,
      osVersion: 11,
      totalRamMb: 16384,
      freeRamMb: 8192,
    );
  }

  DeviceProfile copyWith({
    String? deviceModel,
    DevicePlatform? platform,
    int? osVersion,
    int? apiLevel,
    int? totalRamMb,
    int? freeRamMb,
    AudioHardwareProfile? audioProfile,
    bool? hasMicrophonePermission,
    bool? hasMicrophoneHardware,
    bool? isForegroundServiceAvailable,
    bool? isBackgroundAudioConfigured,
  }) {
    return DeviceProfile(
      deviceModel: deviceModel ?? this.deviceModel,
      platform: platform ?? this.platform,
      osVersion: osVersion ?? this.osVersion,
      apiLevel: apiLevel ?? this.apiLevel,
      totalRamMb: totalRamMb ?? this.totalRamMb,
      freeRamMb: freeRamMb ?? this.freeRamMb,
      audioProfile: audioProfile ?? this.audioProfile,
      hasMicrophonePermission:
          hasMicrophonePermission ?? this.hasMicrophonePermission,
      hasMicrophoneHardware:
          hasMicrophoneHardware ?? this.hasMicrophoneHardware,
      isForegroundServiceAvailable:
          isForegroundServiceAvailable ?? this.isForegroundServiceAvailable,
      isBackgroundAudioConfigured:
          isBackgroundAudioConfigured ?? this.isBackgroundAudioConfigured,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'deviceModel': deviceModel,
      'platform': platform.toContractString(),
      'osVersion': osVersion,
      'apiLevel': apiLevel,
      'totalRamMb': totalRamMb,
      'freeRamMb': freeRamMb,
      'audioProfile': audioProfile.toJson(),
      'hasMicrophonePermission': hasMicrophonePermission,
      'hasMicrophoneHardware': hasMicrophoneHardware,
      'isForegroundServiceAvailable': isForegroundServiceAvailable,
      'isBackgroundAudioConfigured': isBackgroundAudioConfigured,
    };
  }
}

/// Rapport complet d'évaluation de la compatibilité de l'appareil avec la matrice.
@immutable
class DeviceMatrixEvaluation {
  final DeviceProfile profile;
  final DeviceSupportTier tier;
  final bool isSupported;
  final bool isDegraded;
  final bool canRecordTwoHoursOffline;
  final double maxContinuousRecordingHours;
  final List<String> supportedCapabilities;
  final List<String> activeLimitations;
  final List<String> warnings;
  final List<String> blockingErrors;
  final String diagnosticSummary;
  final String recoveryLimitsDescription;

  const DeviceMatrixEvaluation({
    required this.profile,
    required this.tier,
    required this.isSupported,
    required this.isDegraded,
    required this.canRecordTwoHoursOffline,
    required this.maxContinuousRecordingHours,
    required this.supportedCapabilities,
    required this.activeLimitations,
    required this.warnings,
    required this.blockingErrors,
    required this.diagnosticSummary,
    required this.recoveryLimitsDescription,
  });

  Map<String, dynamic> toJson() {
    return {
      'deviceModel': profile.deviceModel,
      'platform': profile.platform.toContractString(),
      'tier': tier.toContractString(),
      'isSupported': isSupported,
      'isDegraded': isDegraded,
      'canRecordTwoHoursOffline': canRecordTwoHoursOffline,
      'maxContinuousRecordingHours': maxContinuousRecordingHours,
      'supportedCapabilities': supportedCapabilities,
      'activeLimitations': activeLimitations,
      'warnings': warnings,
      'blockingErrors': blockingErrors,
      'diagnosticSummary': diagnosticSummary,
      'recoveryLimitsDescription': recoveryLimitsDescription,
    };
  }
}

/// Exception explicite levée lorsqu'un appareil non supporté ou dans une configuration
/// non conforme tente d'engager une captation officielle.
class UnsupportedDeviceException implements Exception {
  final String message;
  final DeviceMatrixEvaluation evaluation;
  final String remediation;

  const UnsupportedDeviceException({
    required this.message,
    required this.evaluation,
    required this.remediation,
  });

  @override
  String toString() =>
      'UnsupportedDeviceException: $message\n'
      'Appareil: ${evaluation.profile.deviceModel} (Tier: ${evaluation.tier.label})\n'
      'Erreurs bloquantes: ${evaluation.blockingErrors.join(", ")}\n'
      'Remédiation: $remediation';
}
