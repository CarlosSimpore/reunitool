import 'dart:async';
import '../models/device_health.dart';
import '../models/device_matrix.dart';

abstract class DeviceMatrixService {
  /// Profil matériel actuellement configuré
  DeviceProfile get currentProfile;

  /// Évaluation courante selon la matrice
  DeviceMatrixEvaluation get currentEvaluation;

  /// Flux réactif des réévaluations de compatibilité
  Stream<DeviceMatrixEvaluation> get onEvaluationChanged;

  /// Évalue un profil d'appareil donné, optionnellement croisé avec un instantané de santé matérielle
  DeviceMatrixEvaluation evaluateDevice(
    DeviceProfile profile, {
    DeviceHealthSnapshot? healthSnapshot,
  });

  /// Met à jour le profil courant et émet la nouvelle évaluation
  void updateProfile(DeviceProfile profile);

  /// Vérifie rapidement si l'appareil est formellement supporté (Tier 1 ou Tier 2)
  bool isDeviceSupported(DeviceProfile profile);

  /// Valide de manière stricte si l'appareil peut démarrer une séance.
  /// Lève [UnsupportedDeviceException] ou [DeviceHealthBlockedException] en cas de refus.
  void assertDeviceCanStart(
    DeviceProfile profile, {
    DeviceHealthSnapshot? healthSnapshot,
  });

  void dispose();
}

/// Implémentation officielle du service de matrice matérielle (Ticket 4.7 / POC-1).
class DefaultDeviceMatrixService implements DeviceMatrixService {
  DeviceProfile _currentProfile;
  late DeviceMatrixEvaluation _currentEvaluation;
  final StreamController<DeviceMatrixEvaluation> _evaluationController =
      StreamController<DeviceMatrixEvaluation>.broadcast();

  DefaultDeviceMatrixService({DeviceProfile? initialProfile})
      : _currentProfile = initialProfile ?? DeviceProfile.androidPixel8Tier1() {
    _currentEvaluation = evaluateDevice(_currentProfile);
  }

  @override
  DeviceProfile get currentProfile => _currentProfile;

  @override
  DeviceMatrixEvaluation get currentEvaluation => _currentEvaluation;

  @override
  Stream<DeviceMatrixEvaluation> get onEvaluationChanged =>
      _evaluationController.stream;

  @override
  void updateProfile(DeviceProfile profile) {
    _currentProfile = profile;
    _currentEvaluation = evaluateDevice(profile);
    if (!_evaluationController.isClosed) {
      _evaluationController.add(_currentEvaluation);
    }
  }

  @override
  bool isDeviceSupported(DeviceProfile profile) {
    final eval = evaluateDevice(profile);
    return eval.isSupported;
  }

  @override
  DeviceMatrixEvaluation evaluateDevice(
    DeviceProfile profile, {
    DeviceHealthSnapshot? healthSnapshot,
  }) {
    final blockingErrors = <String>[];
    final warnings = <String>[];
    final activeLimitations = <String>[];
    final supportedCapabilities = <String>[];

    DeviceSupportTier calculatedTier = DeviceSupportTier.tier1Supported;

    // 1. Contrôle des prérequis matériels microphone et permissions
    if (!profile.hasMicrophoneHardware) {
      blockingErrors.add(
        'Matériel audio manquant : aucun microphone physique utilisable détecté.',
      );
      calculatedTier = DeviceSupportTier.unsupported;
    } else {
      supportedCapabilities.add('Microphone matériel détecté');
    }

    if (!profile.hasMicrophonePermission) {
      blockingErrors.add(
        'Permission système refusée : l\'accès au microphone doit être accordé en permanence.',
      );
      calculatedTier = DeviceSupportTier.unsupported;
    } else {
      supportedCapabilities.add('Permission microphone accordée');
    }

    // 2. Évaluation de l'OS et de la plateforme selon le rapport POC-1
    switch (profile.platform) {
      case DevicePlatform.android:
        final api = profile.apiLevel ?? (profile.osVersion + 20); // Estimation si apiLevel omis
        if (api >= 33) {
          // Android 13, 14, 15 (API 33-35) : Tier 1
          supportedCapabilities.add(
            'Android API $api : Foreground Service type microphone & immunité Doze Mode complète',
          );
          if (!profile.isForegroundServiceAvailable) {
            blockingErrors.add(
              'Service de premier plan (Foreground Service) indisponible sur cet appareil Android.',
            );
            calculatedTier = DeviceSupportTier.unsupported;
          }
        } else if (api >= 31) {
          // Android 12 (API 31-32) : Tier 2 Compatible Dégradé
          if (calculatedTier != DeviceSupportTier.unsupported) {
            calculatedTier = DeviceSupportTier.tier2CompatibleDegraded;
          }
          activeLimitations.add(
            'Android 12 (API $api) : Gestion agressive de veille OEM ; maintien actif sous surveillance',
          );
          warnings.add(
            'Système Tier 2 : veuillez désactiver l\'optimisation de batterie OEM pour Reunitool.',
          );
        } else {
          // Android < 12 (API < 31) : Non Supporté
          calculatedTier = DeviceSupportTier.unsupported;
          blockingErrors.add(
            'Version Android non supportée (API $api < 31). Android 12+ requis pour la captation officielle.',
          );
        }
        break;

      case DevicePlatform.ios:
        if (profile.osVersion >= 17) {
          // iOS 17, 18 : Tier 1
          supportedCapabilities.add(
            'iOS ${profile.osVersion} : AVAudioSessionCategoryRecord & background audio natif',
          );
          if (!profile.isBackgroundAudioConfigured) {
            blockingErrors.add(
              'Configuration audio en arrière-plan (UIBackgroundModes) absente ou invalide.',
            );
            calculatedTier = DeviceSupportTier.unsupported;
          }
        } else if (profile.osVersion == 16) {
          // iOS 16 : Tier 2 Compatible Dégradé
          if (calculatedTier != DeviceSupportTier.unsupported) {
            calculatedTier = DeviceSupportTier.tier2CompatibleDegraded;
          }
          activeLimitations.add(
            'iOS 16 : Prise en charge compatible mais surveillance de charge thermique sur séances de 2h',
          );
          warnings.add(
            'Système Tier 2 : Veillez à brancher l\'appareil lors des réunions de plus d\'une heure.',
          );
        } else {
          // iOS < 16 : Non Supporté
          calculatedTier = DeviceSupportTier.unsupported;
          blockingErrors.add(
            'Version iOS non supportée (${profile.osVersion} < 16). iOS 16+ requis pour la captation officielle.',
          );
        }
        break;

      case DevicePlatform.desktop:
      case DevicePlatform.other:
        calculatedTier = DeviceSupportTier.unsupported;
        blockingErrors.add(
          'Plateforme ${profile.platform.toContractString()} non qualifiée pour les opérations mobiles de terrain.',
        );
        break;
    }

    // 3. Capacités matérielles audio et codec
    final audio = profile.audioProfile;
    supportedCapabilities.add(
      'Codec ${audio.codec} @ ${audio.bitRate ~/ 1000} kbps (${audio.sampleRateHz} Hz Mono)',
    );
    if (audio.hasHardwareEchoCancellation) {
      supportedCapabilities.add('Annulation d\'écho acoustique matérielle (AEC)');
    }
    if (audio.hasHardwareNoiseSuppression) {
      supportedCapabilities.add('Réduction de bruit matérielle (NS)');
    }

    // 4. Évaluation de la contrainte 2 Heures d'enregistrement hors-ligne continu
    bool canRecord2h = calculatedTier.isSupported &&
        (audio.maxContinuousRecordingHours >= 2.0);

    // Besoin en stockage pour 2h : audio + marge de sécurité (SQLite/metadata) = ~165 Mo
    final requiredStorageBytesFor2Hours =
        audio.estimatedBytesFor2Hours + (50 * 1024 * 1024);

    if (healthSnapshot != null) {
      if (healthSnapshot.freeStorageBytes < requiredStorageBytesFor2Hours) {
        canRecord2h = false;
        if (healthSnapshot.isStorageCritical) {
          blockingErrors.add(
            'Espace disque critique (< 150 Mo restants). Impossible de garantir la séance de 2h.',
          );
          calculatedTier = DeviceSupportTier.unsupported;
        } else {
          warnings.add(
            'Espace libre faible (${healthSnapshot.freeStorageMb.toStringAsFixed(1)} Mo). '
            'Un enregistrement de 2h nécessite au moins ${(requiredStorageBytesFor2Hours / (1024 * 1024)).toStringAsFixed(0)} Mo.',
          );
          if (calculatedTier == DeviceSupportTier.tier1Supported) {
            calculatedTier = DeviceSupportTier.tier2CompatibleDegraded;
            activeLimitations.add(
              'Capacité 2h dégradée par contrainte d\'espace disque libre',
            );
          }
        }
      }

      if (healthSnapshot.isBatteryCritical) {
        blockingErrors.add(
          'Niveau de batterie critique (${healthSnapshot.batteryPercentage}% sans chargeur).',
        );
        calculatedTier = DeviceSupportTier.unsupported;
      } else if (healthSnapshot.isBatteryWarning) {
        warnings.add(
          'Batterie faible (${healthSnapshot.batteryPercentage}%). Brancher l\'appareil pour sécuriser les 2h.',
        );
      }
    }

    // 5. Synthèse diagnostique et limites de récupération (Recovery Limits)
    final diagnosticSummary = calculatedTier == DeviceSupportTier.tier1Supported
        ? 'Appareil ${profile.deviceModel} pleinement certifié Tier 1 pour la captation de 2h.'
        : calculatedTier == DeviceSupportTier.tier2CompatibleDegraded
            ? 'Appareil ${profile.deviceModel} compatible Tier 2 avec limitations opérationnelles.'
            : 'Appareil ${profile.deviceModel} non certifié pour la captation officielle.';

    const recoveryLimitsDesc =
        'Garantie POC-1 : Découpage périodique en segments ~60s avec hash scellé SHA-256 en base SQLite locale. '
        'Perte maximale bornée strictement à l\'unsealed chunk en cours (< 60s) en cas de coupure brutale, '
        'avec journalisation automatique d\'un trou TimelineGap (APP_CRASH_RECOVERY) et reprise bit-à-bit.';

    return DeviceMatrixEvaluation(
      profile: profile,
      tier: calculatedTier,
      isSupported: calculatedTier.isSupported,
      isDegraded: calculatedTier.isDegraded,
      canRecordTwoHoursOffline: canRecord2h,
      maxContinuousRecordingHours: audio.maxContinuousRecordingHours,
      supportedCapabilities: supportedCapabilities,
      activeLimitations: activeLimitations,
      warnings: warnings,
      blockingErrors: blockingErrors,
      diagnosticSummary: diagnosticSummary,
      recoveryLimitsDescription: recoveryLimitsDesc,
    );
  }

  @override
  void assertDeviceCanStart(
    DeviceProfile profile, {
    DeviceHealthSnapshot? healthSnapshot,
  }) {
    final eval = evaluateDevice(profile, healthSnapshot: healthSnapshot);
    if (!eval.isSupported || eval.blockingErrors.isNotEmpty) {
      final reasons = eval.blockingErrors.isNotEmpty
          ? eval.blockingErrors.join(' ; ')
          : 'Appareil non supporté par la matrice officielle (${eval.tier.label}).';
      throw UnsupportedDeviceException(
        message: 'Démarrage de la captation refusé : configuration matérielle ou OS non supportée ($reasons).',
        evaluation: eval,
        remediation: eval.blockingErrors.any((e) => e.contains('permission'))
            ? 'Veuillez autoriser l\'accès au microphone dans les réglages système.'
            : eval.blockingErrors.any((e) => e.contains('disque'))
                ? 'Veuillez libérer au moins 500 Mo d\'espace disque sur votre appareil.'
                : eval.blockingErrors.any((e) => e.contains('batterie'))
                    ? 'Veuillez brancher votre appareil sur une source d\'alimentation.'
                    : 'Veuillez utiliser un appareil supporté de la matrice officielle (Android 12+ ou iOS 16+).',
      );
    }
  }

  @override
  void dispose() {
    _evaluationController.close();
  }
}
