import 'package:flutter/foundation.dart';

enum CaptureSourceType {
  mobileMic,
  roomMic,
  importedAudio,
  importedTranscript;

  String toSerializedString() {
    switch (this) {
      case CaptureSourceType.mobileMic:
        return 'MOBILE_MIC';
      case CaptureSourceType.roomMic:
        return 'ROOM_MIC';
      case CaptureSourceType.importedAudio:
        return 'IMPORTED_AUDIO';
      case CaptureSourceType.importedTranscript:
        return 'IMPORTED_TRANSCRIPT';
    }
  }

  static CaptureSourceType fromString(String val) {
    switch (val.toUpperCase()) {
      case 'MOBILE_MIC':
        return CaptureSourceType.mobileMic;
      case 'ROOM_MIC':
        return CaptureSourceType.roomMic;
      case 'IMPORTED_AUDIO':
        return CaptureSourceType.importedAudio;
      case 'IMPORTED_TRANSCRIPT':
        return CaptureSourceType.importedTranscript;
      default:
        throw ArgumentError('Unknown CaptureSourceType: $val');
    }
  }
}

@immutable
class CaptureSource {
  final String id;
  final String sessionId;
  final CaptureSourceType type;
  final String name;
  final bool isPrimary;
  final bool isMock;
  final String adapterDescriptor;
  final Map<String, dynamic> metadata;

  const CaptureSource({
    required this.id,
    required this.sessionId,
    required this.type,
    required this.name,
    this.isPrimary = true,
    this.isMock = true,
    required this.adapterDescriptor,
    this.metadata = const {},
  });

  factory CaptureSource.fromJson(Map<String, dynamic> json) {
    return CaptureSource(
      id: json['id'] as String,
      sessionId: json['sessionId'] as String,
      type: CaptureSourceType.fromString(json['type'] as String),
      name: json['name'] as String,
      isPrimary: json['isPrimary'] as bool? ?? true,
      isMock: json['isMock'] as bool? ?? true,
      adapterDescriptor: json['adapterDescriptor'] as String? ?? 'Fake Tracer Adapter',
      metadata: (json['metadata'] as Map<String, dynamic>?) ?? const {},
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'sessionId': sessionId,
    'type': type.toSerializedString(),
    'name': name,
    'isPrimary': isPrimary,
    'isMock': isMock,
    'adapterDescriptor': adapterDescriptor,
    if (metadata.isNotEmpty) 'metadata': metadata,
  };
}

enum MeetingSessionStatus {
  active,
  paused,
  concluded,
  cancelled;

  String toSerializedString() {
    switch (this) {
      case MeetingSessionStatus.active:
        return 'ACTIVE';
      case MeetingSessionStatus.paused:
        return 'PAUSED';
      case MeetingSessionStatus.concluded:
        return 'CONCLUDED';
      case MeetingSessionStatus.cancelled:
        return 'CANCELLED';
    }
  }

  static MeetingSessionStatus fromString(String val) {
    switch (val.toUpperCase()) {
      case 'ACTIVE':
        return MeetingSessionStatus.active;
      case 'PAUSED':
        return MeetingSessionStatus.paused;
      case 'CONCLUDED':
        return MeetingSessionStatus.concluded;
      case 'CANCELLED':
        return MeetingSessionStatus.cancelled;
      default:
        throw ArgumentError('Unknown MeetingSessionStatus: $val');
    }
  }
}

@immutable
class MeetingSession {
  final String id;
  final String meetingId;
  final String tenantId;
  final int sessionNumber;
  final MeetingSessionStatus status;
  final DateTime startedAt;
  final DateTime? endedAt;
  final List<CaptureSource> captureSources;
  final String idempotencyKey;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MeetingSession({
    required this.id,
    required this.meetingId,
    required this.tenantId,
    required this.sessionNumber,
    required this.status,
    required this.startedAt,
    this.endedAt,
    required this.captureSources,
    required this.idempotencyKey,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isActive => status == MeetingSessionStatus.active;

  MeetingSession copyWith({
    String? id,
    String? meetingId,
    String? tenantId,
    int? sessionNumber,
    MeetingSessionStatus? status,
    DateTime? startedAt,
    DateTime? endedAt,
    List<CaptureSource>? captureSources,
    String? idempotencyKey,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MeetingSession(
      id: id ?? this.id,
      meetingId: meetingId ?? this.meetingId,
      tenantId: tenantId ?? this.tenantId,
      sessionNumber: sessionNumber ?? this.sessionNumber,
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      captureSources: captureSources ?? this.captureSources,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory MeetingSession.fromJson(Map<String, dynamic> json) {
    return MeetingSession(
      id: json['id'] as String,
      meetingId: json['meetingId'] as String,
      tenantId: json['tenantId'] as String,
      sessionNumber: json['sessionNumber'] as int? ?? 1,
      status: MeetingSessionStatus.fromString(json['status'] as String),
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: json['endedAt'] != null ? DateTime.parse(json['endedAt'] as String) : null,
      captureSources: (json['captureSources'] as List<dynamic>? ?? [])
          .map((e) => CaptureSource.fromJson(e as Map<String, dynamic>))
          .toList(),
      idempotencyKey: json['idempotencyKey'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(
        (json.containsKey('updatedAt') ? json['updatedAt'] : json['createdAt'])
            as String,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'meetingId': meetingId,
    'tenantId': tenantId,
    'sessionNumber': sessionNumber,
    'status': status.toSerializedString(),
    'startedAt': startedAt.toUtc().toIso8601String(),
    if (endedAt != null) 'endedAt': endedAt!.toUtc().toIso8601String(),
    'captureSources': captureSources.map((s) => s.toJson()).toList(),
    'idempotencyKey': idempotencyKey,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };
}

@immutable
class StartMeetingCommand {
  final String meetingId;
  final String tenantId;
  final String idempotencyKey;
  final CaptureSourceType sourceType;
  final String? clientSessionId;
  final DateTime? startedAt;

  const StartMeetingCommand({
    required this.meetingId,
    required this.tenantId,
    required this.idempotencyKey,
    this.sourceType = CaptureSourceType.mobileMic,
    this.clientSessionId,
    this.startedAt,
  });

  void validate() {
    if (meetingId.trim().isEmpty) {
      throw ArgumentError('meetingId cannot be blank');
    }
    if (tenantId.trim().isEmpty) {
      throw ArgumentError('tenantId cannot be blank');
    }
    if (idempotencyKey.trim().isEmpty) {
      throw ArgumentError('idempotencyKey cannot be blank');
    }
  }

  Map<String, dynamic> toJson() => {
    'meetingId': meetingId,
    'tenantId': tenantId,
    'idempotencyKey': idempotencyKey,
    'sourceType': sourceType.toSerializedString(),
    if (clientSessionId != null) 'clientSessionId': clientSessionId,
    if (startedAt != null) 'startedAt': startedAt!.toUtc().toIso8601String(),
  };
}
