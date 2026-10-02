import 'package:flutter/foundation.dart';

import 'meeting_session.dart';

void _requireContractFields(
  Map<String, dynamic> json,
  Set<String> fields,
  String contractName,
) {
  final missing = fields.where(
    (field) => !json.containsKey(field) || json[field] == null,
  );
  if (missing.isNotEmpty) {
    throw FormatException(
      '$contractName is missing required fields: ${missing.join(', ')}',
    );
  }
}

final _contractDateTimePattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d(?:\.\d+)?(?:Z|[+-](?:[01]\d|2[0-3]):[0-5]\d)$',
);

DateTime _parseContractDateTime(Object? value, String fieldName) {
  if (value is! String) {
    throw FormatException('$fieldName must be an ISO-8601 date-time');
  }
  final match = _contractDateTimePattern.firstMatch(value);
  if (match == null) {
    throw FormatException('$fieldName must be an ISO-8601 date-time');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final calendarDate = DateTime.utc(year, month, day);
  if (calendarDate.year != year ||
      calendarDate.month != month ||
      calendarDate.day != day) {
    throw FormatException('$fieldName contains an invalid calendar date');
  }
  try {
    return DateTime.parse(value);
  } on FormatException {
    throw FormatException('$fieldName must be an ISO-8601 date-time');
  }
}

enum MeetingContractStatus {
  draft('DRAFT'),
  preparation('PREPARATION'),
  inProgress('IN_PROGRESS'),
  concluded('CONCLUDED'),
  archived('ARCHIVED');

  const MeetingContractStatus(this.serialized);
  final String serialized;

  static MeetingContractStatus fromString(String value) =>
      MeetingContractStatus.values.firstWhere(
        (status) => status.serialized == value,
        orElse: () => throw FormatException('Unknown Meeting status: $value'),
      );
}

enum MeetingCapability {
  meetingCreate('meeting.create'),
  meetingManage('meeting.manage'),
  captureControl('capture.control'),
  transcriptReview('transcript.review'),
  decisionConfirm('decision.confirm'),
  documentSubmit('document.submit'),
  documentApprove('document.approve'),
  actionUpdateOwn('action.update_own'),
  actionManageAll('action.manage_all'),
  rulePackManage('rule_pack.manage'),
  auditRead('audit.read');

  const MeetingCapability(this.serialized);
  final String serialized;

  static MeetingCapability fromString(String value) =>
      MeetingCapability.values.firstWhere(
        (capability) => capability.serialized == value,
        orElse: () => throw FormatException('Unknown capability: $value'),
      );
}

@immutable
class OrganizationContract {
  final String id;
  final String name;
  final String code;
  final int version;

  const OrganizationContract({
    required this.id,
    required this.name,
    required this.code,
    required this.version,
  });

  factory OrganizationContract.fromJson(Map<String, dynamic> json) {
    final organization = OrganizationContract(
      id: json['id'] as String,
      name: json['name'] as String,
      code: json['code'] as String,
      version: json['version'] as int,
    );
    if (organization.id.trim().isEmpty ||
        organization.name.trim().isEmpty ||
        organization.code.trim().isEmpty ||
        organization.version < 1) {
      throw const FormatException('Organization fields are invalid');
    }
    return organization;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'code': code,
    'version': version,
  };
}

@immutable
class MeetingContract {
  final String id;
  final String tenantId;
  final String title;
  final DateTime scheduledAt;
  final String? location;
  final MeetingContractStatus status;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MeetingContract({
    required this.id,
    required this.tenantId,
    required this.title,
    required this.scheduledAt,
    this.location,
    required this.status,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MeetingContract.fromJson(Map<String, dynamic> json) {
    final meeting = MeetingContract(
      id: json['id'] as String,
      tenantId: json['tenantId'] as String,
      title: json['title'] as String,
      scheduledAt: _parseContractDateTime(json['scheduledAt'], 'scheduledAt'),
      location: json['location'] as String?,
      status: MeetingContractStatus.fromString(json['status'] as String),
      version: json['version'] as int,
      createdAt: _parseContractDateTime(json['createdAt'], 'createdAt'),
      updatedAt: _parseContractDateTime(json['updatedAt'], 'updatedAt'),
    );
    if (meeting.id.trim().isEmpty ||
        meeting.tenantId.trim().isEmpty ||
        meeting.title.trim().isEmpty ||
        meeting.version < 1) {
      throw const FormatException('Meeting fields are invalid');
    }
    return meeting;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'tenantId': tenantId,
    'title': title,
    'scheduledAt': scheduledAt.toUtc().toIso8601String(),
    if (location != null) 'location': location,
    'status': status.serialized,
    'version': version,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };
}

@immutable
class MeetingAggregateContract {
  static const currentVersion = 1;

  final int contractVersion;
  final OrganizationContract organization;
  final MeetingContract meeting;
  final List<MeetingSession> sessions;

  const MeetingAggregateContract({
    required this.contractVersion,
    required this.organization,
    required this.meeting,
    required this.sessions,
  });

  factory MeetingAggregateContract.fromJson(Map<String, dynamic> json) {
    final contractVersion = json['contractVersion'] as int;
    if (contractVersion != currentVersion) {
      throw FormatException(
        'Unsupported MeetingAggregate version: $contractVersion',
      );
    }

    final organization = OrganizationContract.fromJson(
      json['organization'] as Map<String, dynamic>,
    );
    final meeting = MeetingContract.fromJson(
      json['meeting'] as Map<String, dynamic>,
    );
    final rawSessions = json['sessions'] as List<dynamic>;
    for (var index = 0; index < rawSessions.length; index++) {
      final rawSession = rawSessions[index] as Map<String, dynamic>;
      _requireContractFields(rawSession, {
        'id',
        'meetingId',
        'tenantId',
        'sessionNumber',
        'status',
        'startedAt',
        'captureSources',
        'idempotencyKey',
        'createdAt',
      }, 'MeetingSession[$index]');
      if (rawSession.containsKey('updatedAt') &&
          rawSession['updatedAt'] == null) {
        throw const FormatException('MeetingSession.updatedAt cannot be null');
      }
      final normalizedSession = Map<String, dynamic>.from(rawSession);
      normalizedSession['updatedAt'] ??= normalizedSession['createdAt'];
      _parseContractDateTime(
        normalizedSession['startedAt'],
        'MeetingSession[$index].startedAt',
      );
      _parseContractDateTime(
        normalizedSession['createdAt'],
        'MeetingSession[$index].createdAt',
      );
      _parseContractDateTime(
        normalizedSession['updatedAt'],
        'MeetingSession[$index].updatedAt',
      );
      if (normalizedSession['endedAt'] != null) {
        _parseContractDateTime(
          normalizedSession['endedAt'],
          'MeetingSession[$index].endedAt',
        );
      }
      final sources = rawSession['captureSources'] as List<dynamic>;
      for (var sourceIndex = 0; sourceIndex < sources.length; sourceIndex++) {
        _requireContractFields(sources[sourceIndex] as Map<String, dynamic>, {
          'id',
          'sessionId',
          'type',
          'name',
          'isPrimary',
          'isMock',
          'adapterDescriptor',
        }, 'CaptureSource[$index][$sourceIndex]');
      }
    }
    final sessions = rawSessions
        .map((value) {
          final raw = Map<String, dynamic>.from(value as Map<String, dynamic>);
          raw['updatedAt'] ??= raw['createdAt'];
          return MeetingSession.fromJson(raw);
        })
        .toList(growable: false);
    if (organization.id != meeting.tenantId) {
      throw const FormatException(
        'Meeting tenantId must match its organization id',
      );
    }
    final sessionNumbers = <int>{};
    for (final session in sessions) {
      if (session.meetingId != meeting.id ||
          session.tenantId != meeting.tenantId) {
        throw const FormatException(
          'Session must belong to its enclosing meeting and tenant',
        );
      }
      if (!sessionNumbers.add(session.sessionNumber)) {
        throw const FormatException(
          'Session numbers must be unique within a meeting',
        );
      }
      if (session.captureSources.any(
        (source) => source.sessionId != session.id,
      )) {
        throw const FormatException('CaptureSource must belong to its session');
      }
    }

    return MeetingAggregateContract(
      contractVersion: contractVersion,
      organization: organization,
      meeting: meeting,
      sessions: sessions,
    );
  }

  Map<String, dynamic> toJson() => {
    'contractVersion': contractVersion,
    'organization': organization.toJson(),
    'meeting': meeting.toJson(),
    'sessions': sessions.map((session) => session.toJson()).toList(),
  };
}

@immutable
class TenantContextContract {
  final String tenantId;
  final String userId;
  final List<MeetingCapability> capabilities;

  const TenantContextContract({
    required this.tenantId,
    required this.userId,
    required this.capabilities,
  });

  factory TenantContextContract.fromJson(Map<String, dynamic> json) {
    if (json.keys.any(
      (key) => !{'tenantId', 'userId', 'capabilities'}.contains(key),
    )) {
      throw const FormatException(
        'Tenant context contains an unsupported field',
      );
    }
    final context = TenantContextContract(
      tenantId: json['tenantId'] as String,
      userId: json['userId'] as String,
      capabilities: (json['capabilities'] as List<dynamic>)
          .map((value) => MeetingCapability.fromString(value as String))
          .toList(growable: false),
    );
    if (context.tenantId.trim().isEmpty || context.userId.trim().isEmpty) {
      throw const FormatException(
        'Tenant context identity fields are required',
      );
    }
    if (context.capabilities.toSet().length != context.capabilities.length) {
      throw const FormatException('Tenant context capabilities must be unique');
    }
    return context;
  }

  Map<String, dynamic> toJson() => {
    'tenantId': tenantId,
    'userId': userId,
    'capabilities': capabilities.map((value) => value.serialized).toList(),
  };
}

@immutable
class CreateMeetingRequestContract {
  final String title;
  final DateTime scheduledAt;
  final String? location;

  const CreateMeetingRequestContract({
    required this.title,
    required this.scheduledAt,
    this.location,
  });

  factory CreateMeetingRequestContract.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('tenantId') || json.containsKey('organizationId')) {
      throw ArgumentError(
        'Tenant scope is derived from the authenticated context',
      );
    }
    if (json.keys.any(
      (key) => !{'title', 'scheduledAt', 'location'}.contains(key),
    )) {
      throw const FormatException(
        'Create Meeting request contains an unsupported field',
      );
    }
    final title = json['title'] as String;
    if (title.trim().isEmpty) {
      throw const FormatException('Meeting title cannot be blank');
    }
    return CreateMeetingRequestContract(
      title: title,
      scheduledAt: _parseContractDateTime(json['scheduledAt'], 'scheduledAt'),
      location: json['location'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'scheduledAt': scheduledAt.toUtc().toIso8601String(),
    if (location != null) 'location': location,
  };
}

@immutable
class StartMeetingSessionRequestContract {
  final CaptureSourceType? sourceType;
  final String? clientSessionId;
  final DateTime? startedAt;

  const StartMeetingSessionRequestContract({
    this.sourceType,
    this.clientSessionId,
    this.startedAt,
  });

  factory StartMeetingSessionRequestContract.fromJson(
    Map<String, dynamic> json,
  ) {
    if (json.containsKey('tenantId') ||
        json.containsKey('organizationId') ||
        json.containsKey('idempotencyKey')) {
      throw ArgumentError(
        'Tenant scope comes from auth and Idempotency-Key is a request header',
      );
    }
    if (json.keys.any(
      (key) => !{'sourceType', 'clientSessionId', 'startedAt'}.contains(key),
    )) {
      throw const FormatException(
        'Start Meeting Session request contains an unsupported field',
      );
    }
    if ([
      'sourceType',
      'clientSessionId',
      'startedAt',
    ].any((field) => json.containsKey(field) && json[field] == null)) {
      throw const FormatException(
        'Start Meeting Session optional fields cannot be null',
      );
    }
    return StartMeetingSessionRequestContract(
      sourceType: json['sourceType'] == null
          ? null
          : CaptureSourceType.fromString(json['sourceType'] as String),
      clientSessionId: json['clientSessionId'] as String?,
      startedAt: json['startedAt'] == null
          ? null
          : _parseContractDateTime(json['startedAt'], 'startedAt'),
    );
  }

  Map<String, dynamic> toJson() => {
    if (sourceType != null) 'sourceType': sourceType!.toSerializedString(),
    if (clientSessionId != null) 'clientSessionId': clientSessionId,
    if (startedAt != null) 'startedAt': startedAt!.toUtc().toIso8601String(),
  };
}

@immutable
class ProblemDetailsContract {
  final String type;
  final String title;
  final int status;
  final String? detail;
  final String? instance;
  final String? code;
  final String? correlationId;
  final Map<String, dynamic> extensions;

  const ProblemDetailsContract({
    required this.type,
    required this.title,
    required this.status,
    this.detail,
    this.instance,
    this.code,
    this.correlationId,
    this.extensions = const {},
  });

  factory ProblemDetailsContract.fromJson(Map<String, dynamic> json) {
    final status = json['status'] as int;
    if (status < 400 || status > 599) {
      throw const FormatException(
        'Problem Details status must be an HTTP error status',
      );
    }
    if ((json['type'] as String).trim().isEmpty ||
        (json['title'] as String).trim().isEmpty) {
      throw const FormatException(
        'Problem Details type and title are required',
      );
    }
    const knownFields = {
      'type',
      'title',
      'status',
      'detail',
      'instance',
      'code',
      'correlationId',
    };
    return ProblemDetailsContract(
      type: json['type'] as String,
      title: json['title'] as String,
      status: status,
      detail: json['detail'] as String?,
      instance: json['instance'] as String?,
      code: json['code'] as String?,
      correlationId: json['correlationId'] as String?,
      extensions: Map<String, dynamic>.fromEntries(
        json.entries.where((entry) => !knownFields.contains(entry.key)),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type,
    'title': title,
    'status': status,
    if (detail != null) 'detail': detail,
    if (instance != null) 'instance': instance,
    if (code != null) 'code': code,
    if (correlationId != null) 'correlationId': correlationId,
    ...extensions,
  };
}

@immutable
class IdempotencyKeyContract {
  static final _uuidV7 = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-7[0-9a-fA-F]{3}-[89aAbB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );

  final String value;

  const IdempotencyKeyContract._(this.value);

  static IdempotencyKeyContract parse(String value) {
    if (!_uuidV7.hasMatch(value)) {
      throw const FormatException('Idempotency-Key must be a UUIDv7');
    }
    return IdempotencyKeyContract._(value.toLowerCase());
  }
}
