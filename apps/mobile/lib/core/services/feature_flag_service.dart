import 'dart:async';

/// Service de gestion des Feature Flags de Reunitool.
/// Conforme aux directives de DELIVERY-PLAN.md :
/// "Use flags for production AI extraction, Assisted markers, non-default Rule Packs..."
class FeatureFlagService {
  bool _assistedMarkersEnabled;

  final StreamController<bool> _assistedMarkersStreamController =
      StreamController<bool>.broadcast();

  FeatureFlagService({
    this._assistedMarkersEnabled = true,
  });

  /// Indique si la fonctionnalité des marqueurs assistés (SCR-M03) est activée.
  bool get isAssistedMarkersEnabled => _assistedMarkersEnabled;

  /// Flux réactif notifiant les changements d'état du flag.
  Stream<bool> get onAssistedMarkersChanged =>
      _assistedMarkersStreamController.stream;

  /// Modifie dynamiquement l'état du flag (utile pour les tests et la configuration à chaud).
  void setAssistedMarkersEnabled(bool enabled) {
    if (_assistedMarkersEnabled != enabled) {
      _assistedMarkersEnabled = enabled;
      _assistedMarkersStreamController.add(enabled);
    }
  }

  /// Réinitialise les flags aux valeurs par défaut
  void reset() {
    setAssistedMarkersEnabled(true);
  }

  void dispose() {
    _assistedMarkersStreamController.close();
  }
}
