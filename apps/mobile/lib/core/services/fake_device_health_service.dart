import 'dart:async';
import '../models/device_health.dart';
import 'device_health_service.dart';

/// Implémentation simulant l'injection de pression batterie et stockage (Ticket 4.5).
class FakeDeviceHealthService implements DeviceHealthService {
  DeviceHealthSnapshot _currentSnapshot;
  HardwareSafeguardStatus _currentStatus;
  HardwareSafeguardStatus _previousStatus;

  final StreamController<DeviceHealthSnapshot> _snapshotController =
      StreamController<DeviceHealthSnapshot>.broadcast();
  final StreamController<HardwareSafeguardStatus> _statusController =
      StreamController<HardwareSafeguardStatus>.broadcast();

  FakeDeviceHealthService({
    int initialFreeStorageBytes = 12 * 1024 * 1024 * 1024, // 12 Go libres par défaut
    int initialTotalStorageBytes = 64 * 1024 * 1024 * 1024, // 64 Go au total
    double initialBatteryLevel = 0.85, // 85%
    bool initialIsCharging = false,
    HardwareSafeguardStatus? initialStatus,
  })  : _currentSnapshot = DeviceHealthSnapshot(
          freeStorageBytes: initialFreeStorageBytes,
          totalStorageBytes: initialTotalStorageBytes,
          batteryLevel: initialBatteryLevel,
          isCharging: initialIsCharging,
          timestampUtc: DateTime.now().toUtc(),
        ),
        _currentStatus = initialStatus ?? HardwareSafeguardStatus.nominal,
        _previousStatus = initialStatus ?? HardwareSafeguardStatus.nominal {
    if (initialStatus == null) {
      _currentStatus = _evaluateSafeguardStatus(_currentSnapshot);
      _previousStatus = _currentStatus;
    }
  }

  @override
  DeviceHealthSnapshot get currentSnapshot => _currentSnapshot;

  @override
  HardwareSafeguardStatus get currentSafeguardStatus => _currentStatus;

  /// Dernier statut observé avant la dernière transition
  HardwareSafeguardStatus get previousSafeguardStatus => _previousStatus;

  @override
  List<String> get activeIssues => _currentSnapshot.activeIssues;

  @override
  Stream<DeviceHealthSnapshot> get onHealthChanged => _snapshotController.stream;

  @override
  Stream<HardwareSafeguardStatus> get onSafeguardStatusChanged => _statusController.stream;

  @override
  bool get isBlocked => _currentStatus == HardwareSafeguardStatus.blocked;

  @override
  bool get isWarning => _currentStatus == HardwareSafeguardStatus.warning;

  @override
  bool get isRecovered => _currentStatus == HardwareSafeguardStatus.recovered;

  @override
  bool get isNominal => _currentStatus == HardwareSafeguardStatus.nominal;

  @override
  Future<DeviceHealthSnapshot> checkHealth() async {
    return _currentSnapshot;
  }

  /// Évalue l'état de la machine à états :
  /// NOMINAL <-> WARNING <-> BLOCKED <-> RECOVERED
  HardwareSafeguardStatus _evaluateSafeguardStatus(DeviceHealthSnapshot snapshot) {
    final isCritical = snapshot.isStorageCritical || snapshot.isBatteryCritical;
    final isWarning = snapshot.isStorageWarning || snapshot.isBatteryWarning;

    if (isCritical) {
      return HardwareSafeguardStatus.blocked;
    } else if (isWarning) {
      return HardwareSafeguardStatus.warning;
    } else {
      // Les conditions matérielles sont saines (>= 500 Mo et (> 15% ou en charge))
      if (_currentStatus == HardwareSafeguardStatus.blocked ||
          _currentStatus == HardwareSafeguardStatus.warning) {
        return HardwareSafeguardStatus.recovered;
      } else if (_currentStatus == HardwareSafeguardStatus.recovered) {
        return HardwareSafeguardStatus.recovered;
      } else {
        return HardwareSafeguardStatus.nominal;
      }
    }
  }

  /// Met à jour les métriques matérielles avec propagation réactive
  void updateHealth({
    int? freeStorageBytes,
    int? totalStorageBytes,
    double? batteryLevel,
    bool? isCharging,
    HardwareSafeguardStatus? explicitStatus,
  }) {
    final newSnapshot = _currentSnapshot.copyWith(
      freeStorageBytes: freeStorageBytes,
      totalStorageBytes: totalStorageBytes,
      batteryLevel: batteryLevel,
      isCharging: isCharging,
      timestampUtc: DateTime.now().toUtc(),
    );

    _currentSnapshot = newSnapshot;

    final newStatus = explicitStatus ?? _evaluateSafeguardStatus(newSnapshot);
    if (newStatus != _currentStatus) {
      _previousStatus = _currentStatus;
      _currentStatus = newStatus;
      if (!_statusController.isClosed) {
        _statusController.add(_currentStatus);
      }
    }

    if (!_snapshotController.isClosed) {
      _snapshotController.add(_currentSnapshot);
    }
  }

  /// Simule une pression sur le stockage local
  void simulateStoragePressure(int freeStorageBytes) {
    updateHealth(freeStorageBytes: freeStorageBytes);
  }

  /// Simule une pression sur la batterie
  void simulateBatteryPressure(double batteryLevel, {bool isCharging = false}) {
    updateHealth(batteryLevel: batteryLevel, isCharging: isCharging);
  }

  /// Rétablit des conditions matérielles nominales
  void simulateNominalConditions() {
    updateHealth(
      freeStorageBytes: 12 * 1024 * 1024 * 1024, // 12 Go
      batteryLevel: 0.85, // 85%
      isCharging: false,
    );
  }

  /// Force un statut spécifique de garde-fou
  void setSafeguardStatus(HardwareSafeguardStatus status) {
    if (_currentStatus != status) {
      _previousStatus = _currentStatus;
      _currentStatus = status;
      if (!_statusController.isClosed) {
        _statusController.add(_currentStatus);
      }
    }
  }

  /// Acquitte le rétablissement pour revenir à NOMINAL
  @override
  void acknowledgeRecovery() {
    if (_currentStatus == HardwareSafeguardStatus.recovered) {
      _previousStatus = HardwareSafeguardStatus.recovered;
      _currentStatus = HardwareSafeguardStatus.nominal;
      if (!_statusController.isClosed) {
        _statusController.add(_currentStatus);
      }
    }
  }

  @override
  void dispose() {
    _snapshotController.close();
    _statusController.close();
  }
}
