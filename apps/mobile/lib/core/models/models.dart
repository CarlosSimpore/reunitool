import 'package:flutter/foundation.dart';
export 'contracts/contracts.dart';
export 'capture_exceptions.dart';
export 'device_health.dart';
export 'device_matrix.dart';
export 'local_chunk_record.dart';

@immutable
class Organization {
  final String id;
  final String name;
  final String code;

  const Organization({
    required this.id,
    required this.name,
    required this.code,
  });
}

enum MeetingStatus {
  draft,
  preparation,
  inProgress,
  concluded,
  archived,
}

@immutable
class Meeting {
  final String id;
  final String organizationId;
  final String title;
  final DateTime scheduledAt;
  final String location;
  final int attendeesCount;
  final MeetingStatus status;
  final List<String> agendaPoints;

  const Meeting({
    required this.id,
    required this.organizationId,
    required this.title,
    required this.scheduledAt,
    required this.location,
    required this.attendeesCount,
    required this.status,
    required this.agendaPoints,
  });
}

enum ActionPriority { low, medium, high, urgent }

enum ActionStatus { pending, inProgress, completed }

@immutable
class ActionItem {
  final String id;
  final String title;
  final String assigneeName;
  final DateTime dueDate;
  final ActionPriority priority;
  final ActionStatus status;

  const ActionItem({
    required this.id,
    required this.title,
    required this.assigneeName,
    required this.dueDate,
    required this.priority,
    required this.status,
  });
}
