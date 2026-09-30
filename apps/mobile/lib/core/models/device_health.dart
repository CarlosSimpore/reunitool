import 'package:flutter/foundation.dart';

/// Statut de la machine à états des alertes et garde-fous matériels (Ticket 4.5).
enum HardwareSafeguardStatus {
  nominal,
  warning,
  blocked,
  recovered;

  String toContractString() {
    switch (this) {
      case HardwareSafeguardStatus.nominal:
        return 'NOMINAL';
      case HardwareSafeguardStatus.warning:
        return 'WARNING';
      case HardwareSafeguardStatus.blocked:
        return 'BLOCKED';
      case HardwareSafeguardStatus.recovered:
        return 'RECOVERED';
    }
  }

  static HardwareSafeguardStatus fromString(String val) {
    switch (val.toUpperCase()) {
      case 'WARNING':
        return HardwareSafeguardStatus.warning;
      case 'BLOCKED':
        return HardwareSafeguardStatus.blocked;
      case 'RECOVERED':
        return HardwareSafeguardStatus.recovered;
      case 'NOMINAL':
      default:
        return HardwareSafeguardStatus.nominal;
    }
  }
}

/// Seuils stricts de protection matérielle
class DeviceHealthThresholds {
  /// Alerte sous 500 Mo d'espace libre
  static const int storageWarningBytes = 500 * 1024 * 1024; // 524,288,000 octets

  /// Blocage sous 150 Mo d'espace libre
  static const int storageCriticalBytes = 150 * 1024 * 1024; // 157,286,400 octets

  /// Alerte sous 15% de batterie sans chargeur branché
  static const double batteryWarningLevel = 0.15;

  /// Blocage sous 5% de batterie sans chargeur branché
  static const double batteryCriticalLevel = 0.05;
}

/// Instantané des métriques réelles de stockage et batterie
@immutable
class DeviceHealthSnapshot {
  final int freeStorageBytes;
  final int totalStorageBytes;
  final double batteryLevel; // Valeur normalisée entre 0.0 et 1.0
  final bool isCharging;
  final DateTime timestampUtc;

  const DeviceHealthSnapshot({
    required this.freeStorageBytes,
    required this.totalStorageBytes,
    required this.batteryLevel,
    required this.isCharging,
    required this.timestampUtc,
  });

  double get freeStorageMb => freeStorageBytes / (1024 * 1024);
  double get totalStorageMb => totalStorageBytes / (1024 * 1024);
  double get freeStorageGb => freeStorageBytes / (1024 * 1024 * 1024);
  double get totalStorageGb => totalStorageBytes / (1024 * 1024 * 1024);

  int get batteryPercentage => (batteryLevel * 100).round().clamp(0, 100);

  double get storageUsageRatio => totalStorageBytes > 0
      ? ((totalStorageBytes - freeStorageBytes) / totalStorageBytes).clamp(0.0, 1.0)
      : 0.0;

  bool get isStorageCritical => freeStorageBytes < DeviceHealthThresholds.storageCriticalBytes;
  bool get isStorageWarning =>
      freeStorageBytes >= DeviceHealthThresholds.storageCriticalBytes &&
      freeStorageBytes < DeviceHealthThresholds.storageWarningBytes;

  bool get isBatteryCritical =>
      !isCharging && batteryLevel <= DeviceHealthThresholds.batteryCriticalLevel;
  bool get isBatteryWarning =>
      !isCharging &&
      batteryLevel > DeviceHealthThresholds.batteryCriticalLevel &&
      batteryLevel <= DeviceHealthThresholds.batteryWarningLevel;

  List<String> get activeIssues {
    final issues = <String>[];
    if (isStorageCritical) {
      issues.add(
        'Espace disque critique (< 150 Mo restants : ${freeStorageMb.toStringAsFixed(1)} Mo)',
      );
    } else if (isStorageWarning) {
      issues.add(
        'Espace disque faible (< 500 Mo restants : ${freeStorageMb.toStringAsFixed(1)} Mo)',
      );
    }

    if (isBatteryCritical) {
      issues.add(
        'Batterie critique (≤ 5% sans chargeur : $batteryPercentage%)',
      );
    } else if (isBatteryWarning) {
      issues.add(
        'Batterie faible (≤ 15% sans chargeur : $batteryPercentage%)',
      );
    }
    return issues;
  }

  DeviceHealthSnapshot copyWith({
    int? freeStorageBytes,
    int? totalStorageBytes,
    double? batteryLevel,
    bool? isCharging,
    DateTime? timestampUtc,
  }) {
    return DeviceHealthSnapshot(
      freeStorageBytes: freeStorageBytes ?? this.freeStorageBytes,
      totalStorageBytes: totalStorageBytes ?? this.totalStorageBytes,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      isCharging: isCharging ?? this.isCharging,
      timestampUtc: timestampUtc ?? this.timestampUtc,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'freeStorageBytes': freeStorageBytes,
      'totalStorageBytes': totalStorageBytes,
      'batteryLevel': batteryLevel,
      'isCharging': isCharging,
      'timestampUtc': timestampUtc.toIso8601String(),
    };
  }

  factory DeviceHealthSnapshot.fromJson(Map<String, dynamic> json) {
    return DeviceHealthSnapshot(
      freeStorageBytes: json['freeStorageBytes'] as int,
      totalStorageBytes: json['totalStorageBytes'] as int,
      batteryLevel: (json['batteryLevel'] as num).toDouble(),
      isCharging: json['isCharging'] as bool,
      timestampUtc: DateTime.parse(json['timestampUtc'] as String),
    );
  }
}

/// Exception explicite lancée lors du refus d'une commande de démarrage
/// causé par des conditions matérielles critiques (Ticket 4.5).
class DeviceHealthBlockedException implements Exception {
  final String message;
  final HardwareSafeguardStatus status;
  final List<String> issues;
  final DeviceHealthSnapshot? snapshot;

  const DeviceHealthBlockedException(
    this.message, {
    this.status = HardwareSafeguardStatus.blocked,
    this.issues = const [],
    this.snapshot,
  });

  @override
  String toString() => message;
}
