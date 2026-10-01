import 'dart:async';

/// États possibles du moteur d'enregistrement audio résilient (Ticket 4.7).
enum RecorderState {
  /// Aucune session active. Prêt pour démarrer une nouvelle capture.
  idle,

  /// Enregistrement actif d'un chunk audio en cours.
  recording,

  /// Rotation séquentielle : scellement SHA-256 du chunk achevé et amorçage du suivant.
  rotating,

  /// Enregistrement suspendu suite à un événement système (appel entrant, alarme,
  /// verrouillage OEM, perte de focus audio, alerte matérielle critique).
  interrupted,

  /// Finalisation de la session : scellement du dernier chunk et libération des ressources.
  stopping,

  /// Récupération post-crash d'une session orpheline ou non scellée.
  recovering;

  String toContractString() {
    switch (this) {
      case RecorderState.idle:
        return 'IDLE';
      case RecorderState.recording:
        return 'RECORDING';
      case RecorderState.rotating:
        return 'ROTATING';
      case RecorderState.interrupted:
        return 'INTERRUPTED';
      case RecorderState.stopping:
        return 'STOPPING';
      case RecorderState.recovering:
        return 'RECOVERING';
    }
  }

  bool get isRecording => this == RecorderState.recording;
  bool get isInterrupted => this == RecorderState.interrupted;
  bool get isIdle => this == RecorderState.idle;
  bool get isBusy => this != RecorderState.idle;
}

/// Transition enregistrée pour audit et traçabilité opérationnelle.
class RecorderStateTransition {
  final RecorderState from;
  final RecorderState to;
  final String action;
  final DateTime timestamp;
  final String? reason;

  const RecorderStateTransition({
    required this.from,
    required this.to,
    required this.action,
    required this.timestamp,
    this.reason,
  });

  @override
  String toString() =>
      '${timestamp.toIso8601String()}: ${from.name} -> ${to.name} ($action${reason != null ? " : $reason" : ""})';
}

/// Machine à états formelle et unifiée pour le moteur d'enregistrement (Ticket 4.7).
/// Élimine toute duplication d'état et garantit l'impossibilité de mutation partielle
/// sur transition invalide.
class RecorderStateMachine {
  RecorderState _state = RecorderState.idle;
  final StreamController<RecorderState> _stateController =
      StreamController<RecorderState>.broadcast();
  final List<RecorderStateTransition> _history = [];

  RecorderState get state => _state;
  bool get isRecording => _state == RecorderState.recording;
  bool get isInterrupted => _state == RecorderState.interrupted;
  bool get isIdle => _state == RecorderState.idle;
  bool get isRotating => _state == RecorderState.rotating;
  bool get isStopping => _state == RecorderState.stopping;
  bool get isRecovering => _state == RecorderState.recovering;

  Stream<RecorderState> get onStateChanged => _stateController.stream;
  List<RecorderStateTransition> get transitionHistory => List.unmodifiable(_history);

  /// Vérifie si une transition donnée est légale selon le graphe d'états
  bool canTransition(RecorderState target) {
    switch (_state) {
      case RecorderState.idle:
        return target == RecorderState.recording || target == RecorderState.recovering;

      case RecorderState.recording:
        return target == RecorderState.rotating ||
            target == RecorderState.interrupted ||
            target == RecorderState.stopping;

      case RecorderState.rotating:
        return target == RecorderState.recording || target == RecorderState.stopping;

      case RecorderState.interrupted:
        return target == RecorderState.recording || target == RecorderState.stopping;

      case RecorderState.stopping:
        return target == RecorderState.idle;

      case RecorderState.recovering:
        return target == RecorderState.idle || target == RecorderState.recording;
    }
  }

  /// Applique une transition de manière stricte. En cas de transition interdite,
  /// une StateError est levée sans aucune mutation de l'état actuel.
  void transitionTo(RecorderState target, {required String action, String? reason}) {
    if (_state == target) {
      // Déjà dans cet état (idempotent)
      return;
    }

    if (!canTransition(target)) {
      throw StateError(
        'Transition interdite de la machine à états de captation : ${_state.toContractString()} -> ${target.toContractString()} (Action: $action).',
      );
    }

    final previous = _state;
    _state = target;

    final transition = RecorderStateTransition(
      from: previous,
      to: target,
      action: action,
      timestamp: DateTime.now(),
      reason: reason,
    );
    _history.add(transition);

    if (!_stateController.isClosed) {
      _stateController.add(_state);
    }
  }

  // --- Actions d'orchestration typées ---

  void startRecording({String? reason}) {
    transitionTo(RecorderState.recording, action: 'startRecording', reason: reason);
  }

  void beginRotation({String? reason}) {
    transitionTo(RecorderState.rotating, action: 'beginRotation', reason: reason);
  }

  void completeRotation({String? reason}) {
    transitionTo(RecorderState.recording, action: 'completeRotation', reason: reason);
  }

  void interrupt({String? reason}) {
    transitionTo(RecorderState.interrupted, action: 'interrupt', reason: reason);
  }

  void resumeRecording({String? reason}) {
    transitionTo(RecorderState.recording, action: 'resumeRecording', reason: reason);
  }

  void beginStop({String? reason}) {
    transitionTo(RecorderState.stopping, action: 'beginStop', reason: reason);
  }

  void completeStop({String? reason}) {
    transitionTo(RecorderState.idle, action: 'completeStop', reason: reason);
  }

  void beginRecovery({String? reason}) {
    transitionTo(RecorderState.recovering, action: 'beginRecovery', reason: reason);
  }

  void completeRecovery({String? reason}) {
    transitionTo(RecorderState.idle, action: 'completeRecovery', reason: reason);
  }

  /// Réinitialise la machine d'état (ex: nettoyage de tests)
  void reset() {
    _state = RecorderState.idle;
    _history.clear();
    if (!_stateController.isClosed) {
      _stateController.add(_state);
    }
  }

  void dispose() {
    _stateController.close();
  }
}
