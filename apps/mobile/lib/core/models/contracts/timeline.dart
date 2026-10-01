enum GapReason {
  osInterruption,
  callIncoming,
  audioFocusLoss,
  screenLockOemSleep,
  permissionRevoked,
  priorityAlarm,
  networkOffline,
  appCrashRecovery,
  manualPause;

  static GapReason fromString(String val) {
    switch (val) {
      case 'OS_INTERRUPTION':
        return GapReason.osInterruption;
      case 'CALL_INCOMING':
        return GapReason.callIncoming;
      case 'AUDIO_FOCUS_LOSS':
        return GapReason.audioFocusLoss;
      case 'SCREEN_LOCK_OEM_SLEEP':
        return GapReason.screenLockOemSleep;
      case 'PERMISSION_REVOKED':
        return GapReason.permissionRevoked;
      case 'PRIORITY_ALARM':
        return GapReason.priorityAlarm;
      case 'NETWORK_OFFLINE':
        return GapReason.networkOffline;
      case 'APP_CRASH_RECOVERY':
        return GapReason.appCrashRecovery;
      case 'MANUAL_PAUSE':
      default:
        return GapReason.manualPause;
    }
  }

  String toContractString() {
    switch (this) {
      case GapReason.osInterruption:
        return 'OS_INTERRUPTION';
      case GapReason.callIncoming:
        return 'CALL_INCOMING';
      case GapReason.audioFocusLoss:
        return 'AUDIO_FOCUS_LOSS';
      case GapReason.screenLockOemSleep:
        return 'SCREEN_LOCK_OEM_SLEEP';
      case GapReason.permissionRevoked:
        return 'PERMISSION_REVOKED';
      case GapReason.priorityAlarm:
        return 'PRIORITY_ALARM';
      case GapReason.networkOffline:
        return 'NETWORK_OFFLINE';
      case GapReason.appCrashRecovery:
        return 'APP_CRASH_RECOVERY';
      case GapReason.manualPause:
        return 'MANUAL_PAUSE';
    }
  }
}

class TimeRange {
  final int startMs;
  final int endMs;

  const TimeRange({
    required this.startMs,
    required this.endMs,
  });

  int get durationMs => endMs - startMs;

  factory TimeRange.fromJson(Map<String, dynamic> json) {
    return TimeRange(
      startMs: json['startMs'] as int,
      endMs: json['endMs'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'startMs': startMs,
      'endMs': endMs,
    };
  }
}

class TimelineGap {
  final String id;
  final String sessionId;
  final int startMs;
  final int endMs;
  final GapReason reason;
  final DateTime observedAtUtc;

  const TimelineGap({
    required this.id,
    required this.sessionId,
    required this.startMs,
    required this.endMs,
    required this.reason,
    required this.observedAtUtc,
  });

  int get durationMs => endMs - startMs;

  factory TimelineGap.fromJson(Map<String, dynamic> json) {
    return TimelineGap(
      id: json['id'] as String,
      sessionId: json['sessionId'] as String,
      startMs: json['startMs'] as int,
      endMs: json['endMs'] as int,
      reason: GapReason.fromString(json['reason'] as String),
      observedAtUtc: DateTime.parse(json['observedAtUtc'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sessionId': sessionId,
      'startMs': startMs,
      'endMs': endMs,
      'reason': reason.toContractString(),
      'observedAtUtc': observedAtUtc.toIso8601String(),
    };
  }
}
