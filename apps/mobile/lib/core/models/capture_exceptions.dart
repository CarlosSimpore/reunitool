// Exceptions spécifiques au cycle de vie de la captation audio résiliente
// et à la commande Start Meeting Now (Ticket 3.7 / Épic 4).

/// Exception levée lorsque l'autorisation d'accès au microphone système est refusée.
class MicrophonePermissionDeniedException implements Exception {
  final String message;

  const MicrophonePermissionDeniedException([
    this.message = 'Démarrage refusé : l\'autorisation d\'accès au microphone a été refusée.',
  ]);

  @override
  String toString() => 'MicrophonePermissionDeniedException: $message';
}

/// Exception levée lorsque l'enregistreur audio système ou matériel est indisponible
/// (occupé par un autre processus, en conflit d'accès exclusif, ou défaillant).
class AudioRecorderUnavailableException implements Exception {
  final String message;
  final Object? cause;

  const AudioRecorderUnavailableException(
    this.message, {
    this.cause,
  });

  @override
  String toString() => 'AudioRecorderUnavailableException: $message${cause != null ? ' (Cause: $cause)' : ''}';
}
