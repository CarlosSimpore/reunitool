import 'dart:async';
import '../models/device_health.dart';

/// Contrat du service de surveillance et de mesure des ressources matérielles (Ticket 4.5).
abstract class DeviceHealthService {
  /// Instantané actuel des mesures de l'appareil
  DeviceHealthSnapshot get currentSnapshot;

  /// Statut actuel de la machine à états des garde-fous
  HardwareSafeguardStatus get currentSafeguardStatus;

  /// Liste des anomalies actives
  List<String> get activeIssues;

  /// Flux réactif des mises à jour des mesures de santé
  Stream<DeviceHealthSnapshot> get onHealthChanged;

  /// Flux réactif des transitions de garde-fous (NOMINAL <-> WARNING <-> BLOCKED <-> RECOVERED)
  Stream<HardwareSafeguardStatus> get onSafeguardStatusChanged;

  /// Indique si les ressources sont sous le seuil critique interdisant la captation
  bool get isBlocked;

  /// Indique si les ressources sont sous un seuil d'avertissement
  bool get isWarning;

  /// Indique si les ressources viennent d'être rétablies après une alerte ou un blocage
  bool get isRecovered;

  /// Indique si les ressources sont pleinement saines
  bool get isNominal;

  /// Vérifie et rafraîchit l'instantané de santé
  Future<DeviceHealthSnapshot> checkHealth();

  /// Acquitte le retour à la normale pour basculer de RECOVERED vers NOMINAL
  void acknowledgeRecovery();

  /// Libère les ressources et flux sous-jacents
  void dispose();
}
