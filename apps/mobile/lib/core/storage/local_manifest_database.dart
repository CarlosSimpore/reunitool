import 'dart:async';
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../models/contracts/media_asset.dart';
import '../models/contracts/meeting_session.dart';
import '../models/contracts/timeline.dart';

class ActiveCaptureSession {
  final String sessionId;
  final String meetingId;
  final String tenantId;
  final DateTime startedAtUtc;
  final int currentChunkIndex;
  final int currentChunkStartMs;
  final String currentChunkFilePath;
  final bool isInterrupted;
  final DateTime lastHeartbeatUtc;

  const ActiveCaptureSession({
    required this.sessionId,
    required this.meetingId,
    required this.tenantId,
    required this.startedAtUtc,
    required this.currentChunkIndex,
    required this.currentChunkStartMs,
    required this.currentChunkFilePath,
    this.isInterrupted = false,
    required this.lastHeartbeatUtc,
  });

  ActiveCaptureSession copyWith({
    int? currentChunkIndex,
    int? currentChunkStartMs,
    String? currentChunkFilePath,
    bool? isInterrupted,
    DateTime? lastHeartbeatUtc,
  }) {
    return ActiveCaptureSession(
      sessionId: sessionId,
      meetingId: meetingId,
      tenantId: tenantId,
      startedAtUtc: startedAtUtc,
      currentChunkIndex: currentChunkIndex ?? this.currentChunkIndex,
      currentChunkStartMs: currentChunkStartMs ?? this.currentChunkStartMs,
      currentChunkFilePath: currentChunkFilePath ?? this.currentChunkFilePath,
      isInterrupted: isInterrupted ?? this.isInterrupted,
      lastHeartbeatUtc: lastHeartbeatUtc ?? this.lastHeartbeatUtc,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'session_id': sessionId,
      'meeting_id': meetingId,
      'tenant_id': tenantId,
      'started_at_utc': startedAtUtc.toIso8601String(),
      'current_chunk_index': currentChunkIndex,
      'current_chunk_start_ms': currentChunkStartMs,
      'current_chunk_file_path': currentChunkFilePath,
      'is_interrupted': isInterrupted ? 1 : 0,
      'last_heartbeat_utc': lastHeartbeatUtc.toIso8601String(),
    };
  }

  factory ActiveCaptureSession.fromMap(Map<String, dynamic> map) {
    return ActiveCaptureSession(
      sessionId: map['session_id'] as String,
      meetingId: map['meeting_id'] as String,
      tenantId: map['tenant_id'] as String,
      startedAtUtc: DateTime.parse(map['started_at_utc'] as String),
      currentChunkIndex: map['current_chunk_index'] as int,
      currentChunkStartMs: map['current_chunk_start_ms'] as int,
      currentChunkFilePath: map['current_chunk_file_path'] as String,
      isInterrupted: (map['is_interrupted'] as int) == 1,
      lastHeartbeatUtc: DateTime.parse(map['last_heartbeat_utc'] as String),
    );
  }
}

class LocalManifestDatabase {
  Database? _db;

  LocalManifestDatabase([Database? db]) : _db = db;

  bool get isOpen => _db != null && _db!.isOpen;

  Future<void> init({Database? customDb, String? path}) async {
    if (customDb != null) {
      _db = customDb;
      return;
    }
    final dbPath = path ?? 'reunitool_local_manifest.db';
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await _createTables(db);
      },
    );
  }

  static Future<void> _createTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_chunks (
        session_id TEXT NOT NULL,
        chunk_index INTEGER NOT NULL,
        session_start_ms INTEGER NOT NULL,
        session_end_ms INTEGER NOT NULL,
        duration_ms INTEGER NOT NULL,
        byte_length INTEGER NOT NULL,
        sha256 TEXT NOT NULL,
        sealed_at_utc TEXT NOT NULL,
        local_file_path TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'RECORDED',
        upload_retry_count INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (session_id, chunk_index)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS timeline_gaps (
        id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        start_ms INTEGER NOT NULL,
        end_ms INTEGER NOT NULL,
        reason TEXT NOT NULL,
        observed_at_utc TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS active_sessions (
        session_id TEXT PRIMARY KEY,
        meeting_id TEXT NOT NULL,
        tenant_id TEXT NOT NULL,
        started_at_utc TEXT NOT NULL,
        current_chunk_index INTEGER NOT NULL,
        current_chunk_start_ms INTEGER NOT NULL,
        current_chunk_file_path TEXT NOT NULL,
        is_interrupted INTEGER NOT NULL DEFAULT 0,
        last_heartbeat_utc TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS meeting_sessions (
        id TEXT PRIMARY KEY,
        meeting_id TEXT NOT NULL,
        tenant_id TEXT NOT NULL,
        session_number INTEGER NOT NULL,
        status TEXT NOT NULL,
        started_at_utc TEXT NOT NULL,
        ended_at_utc TEXT,
        idempotency_key TEXT NOT NULL,
        capture_sources_json TEXT NOT NULL,
        created_at_utc TEXT NOT NULL,
        updated_at_utc TEXT NOT NULL
      )
    ''');
  }

  Future<void> insertChunk(RecordingChunk chunk, {String syncStatus = 'RECORDED'}) async {
    final db = _ensureDb();
    await db.insert(
      'local_chunks',
      {
        'session_id': chunk.sessionId,
        'chunk_index': chunk.chunkIndex,
        'session_start_ms': chunk.sessionStartMs,
        'session_end_ms': chunk.sessionEndMs,
        'duration_ms': chunk.durationMs,
        'byte_length': chunk.byteLength,
        'sha256': chunk.sha256,
        'sealed_at_utc': chunk.sealedAtUtc.toIso8601String(),
        'local_file_path': chunk.localFilePath ?? '',
        'sync_status': syncStatus,
        'upload_retry_count': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<RecordingChunk>> getChunksForSession(String sessionId) async {
    final db = _ensureDb();
    final rows = await db.query(
      'local_chunks',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'chunk_index ASC',
    );

    return rows.map((r) => RecordingChunk(
      sessionId: r['session_id'] as String,
      chunkIndex: r['chunk_index'] as int,
      sessionStartMs: r['session_start_ms'] as int,
      sessionEndMs: r['session_end_ms'] as int,
      durationMs: r['duration_ms'] as int,
      byteLength: r['byte_length'] as int,
      sha256: r['sha256'] as String,
      sealedAtUtc: DateTime.parse(r['sealed_at_utc'] as String),
      localFilePath: (r['local_file_path'] as String?)?.isNotEmpty == true
          ? r['local_file_path'] as String
          : null,
    )).toList();
  }

  Future<RecordingChunk?> getChunk(String sessionId, int chunkIndex) async {
    final db = _ensureDb();
    final rows = await db.query(
      'local_chunks',
      where: 'session_id = ? AND chunk_index = ?',
      whereArgs: [sessionId, chunkIndex],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return RecordingChunk(
      sessionId: r['session_id'] as String,
      chunkIndex: r['chunk_index'] as int,
      sessionStartMs: r['session_start_ms'] as int,
      sessionEndMs: r['session_end_ms'] as int,
      durationMs: r['duration_ms'] as int,
      byteLength: r['byte_length'] as int,
      sha256: r['sha256'] as String,
      sealedAtUtc: DateTime.parse(r['sealed_at_utc'] as String),
      localFilePath: (r['local_file_path'] as String?)?.isNotEmpty == true
          ? r['local_file_path'] as String
          : null,
    );
  }

  Future<void> updateChunkSyncStatus(
    String sessionId,
    int chunkIndex,
    String syncStatus,
  ) async {
    final db = _ensureDb();
    await db.update(
      'local_chunks',
      {'sync_status': syncStatus},
      where: 'session_id = ? AND chunk_index = ?',
      whereArgs: [sessionId, chunkIndex],
    );
  }

  Future<void> insertTimelineGap(TimelineGap gap) async {
    final db = _ensureDb();
    await db.insert(
      'timeline_gaps',
      {
        'id': gap.id,
        'session_id': gap.sessionId,
        'start_ms': gap.startMs,
        'end_ms': gap.endMs,
        'reason': gap.reason.toContractString(),
        'observed_at_utc': gap.observedAtUtc.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<TimelineGap>> getGapsForSession(String sessionId) async {
    final db = _ensureDb();
    final rows = await db.query(
      'timeline_gaps',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'start_ms ASC',
    );

    return rows.map((r) => TimelineGap(
      id: r['id'] as String,
      sessionId: r['session_id'] as String,
      startMs: r['start_ms'] as int,
      endMs: r['end_ms'] as int,
      reason: GapReason.fromString(r['reason'] as String),
      observedAtUtc: DateTime.parse(r['observed_at_utc'] as String),
    )).toList();
  }

  Future<RecordingChunk?> getLastSealedChunk(String sessionId) async {
    final db = _ensureDb();
    final rows = await db.query(
      'local_chunks',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'chunk_index DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return RecordingChunk(
      sessionId: r['session_id'] as String,
      chunkIndex: r['chunk_index'] as int,
      sessionStartMs: r['session_start_ms'] as int,
      sessionEndMs: r['session_end_ms'] as int,
      durationMs: r['duration_ms'] as int,
      byteLength: r['byte_length'] as int,
      sha256: r['sha256'] as String,
      sealedAtUtc: DateTime.parse(r['sealed_at_utc'] as String),
      localFilePath: (r['local_file_path'] as String?)?.isNotEmpty == true
          ? r['local_file_path'] as String
          : null,
    );
  }

  Future<void> deleteChunk(String sessionId, int chunkIndex) async {
    final db = _ensureDb();
    await db.delete(
      'local_chunks',
      where: 'session_id = ? AND chunk_index = ?',
      whereArgs: [sessionId, chunkIndex],
    );
  }

  Future<void> saveActiveSession(ActiveCaptureSession session) async {
    final db = _ensureDb();
    await db.insert(
      'active_sessions',
      session.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<ActiveCaptureSession?> getActiveSession() async {
    final db = _ensureDb();
    final rows = await db.query('active_sessions', limit: 1);
    if (rows.isEmpty) return null;
    return ActiveCaptureSession.fromMap(rows.first);
  }

  Future<void> clearActiveSession(String sessionId) async {
    final db = _ensureDb();
    await db.delete(
      'active_sessions',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<void> saveMeetingSession(MeetingSession session) async {
    final db = _ensureDb();
    await db.insert(
      'meeting_sessions',
      {
        'id': session.id,
        'meeting_id': session.meetingId,
        'tenant_id': session.tenantId,
        'session_number': session.sessionNumber,
        'status': session.status.toSerializedString(),
        'started_at_utc': session.startedAt.toUtc().toIso8601String(),
        'ended_at_utc': session.endedAt?.toUtc().toIso8601String(),
        'idempotency_key': session.idempotencyKey,
        'capture_sources_json': jsonEncode(session.captureSources.map((s) => s.toJson()).toList()),
        'created_at_utc': session.createdAt.toUtc().toIso8601String(),
        'updated_at_utc': session.updatedAt.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<MeetingSession?> getMeetingSession(String sessionId) async {
    final db = _ensureDb();
    final rows = await db.query(
      'meeting_sessions',
      where: 'id = ?',
      whereArgs: [sessionId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _mapRowToMeetingSession(rows.first);
  }

  Future<MeetingSession?> getActiveMeetingSessionForMeeting(String meetingId) async {
    final db = _ensureDb();
    final rows = await db.query(
      'meeting_sessions',
      where: 'meeting_id = ? AND status = ?',
      whereArgs: [meetingId, MeetingSessionStatus.active.toSerializedString()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _mapRowToMeetingSession(rows.first);
  }

  Future<MeetingSession?> getSessionByIdempotencyKey(String idempotencyKey) async {
    final db = _ensureDb();
    final rows = await db.query(
      'meeting_sessions',
      where: 'idempotency_key = ?',
      whereArgs: [idempotencyKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _mapRowToMeetingSession(rows.first);
  }

  Future<List<MeetingSession>> getMeetingSessionsForMeeting(String meetingId) async {
    final db = _ensureDb();
    final rows = await db.query(
      'meeting_sessions',
      where: 'meeting_id = ?',
      whereArgs: [meetingId],
      orderBy: 'session_number ASC',
    );
    return rows.map(_mapRowToMeetingSession).toList();
  }

  Future<void> updateMeetingSessionStatus(
    String sessionId,
    MeetingSessionStatus status, {
    DateTime? endedAt,
  }) async {
    final db = _ensureDb();
    final now = DateTime.now().toUtc();
    final values = <String, dynamic>{
      'status': status.toSerializedString(),
      'updated_at_utc': now.toIso8601String(),
    };
    if (endedAt != null) {
      values['ended_at_utc'] = endedAt.toUtc().toIso8601String();
    }
    await db.update(
      'meeting_sessions',
      values,
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<List<MeetingSession>> getUnconcludedMeetingSessions() async {
    final db = _ensureDb();
    final rows = await db.query(
      'meeting_sessions',
      where: 'status = ?',
      whereArgs: [MeetingSessionStatus.active.toSerializedString()],
      orderBy: 'started_at_utc DESC',
    );
    return rows.map(_mapRowToMeetingSession).toList();
  }

  MeetingSession _mapRowToMeetingSession(Map<String, dynamic> r) {
    final sourcesList = (jsonDecode(r['capture_sources_json'] as String) as List<dynamic>)
        .map((s) => CaptureSource.fromJson(s as Map<String, dynamic>))
        .toList();
    return MeetingSession(
      id: r['id'] as String,
      meetingId: r['meeting_id'] as String,
      tenantId: r['tenant_id'] as String,
      sessionNumber: r['session_number'] as int,
      status: MeetingSessionStatus.fromString(r['status'] as String),
      startedAt: DateTime.parse(r['started_at_utc'] as String),
      endedAt: r['ended_at_utc'] != null ? DateTime.parse(r['ended_at_utc'] as String) : null,
      captureSources: sourcesList,
      idempotencyKey: r['idempotency_key'] as String,
      createdAt: DateTime.parse(r['created_at_utc'] as String),
      updatedAt: DateTime.parse(r['updated_at_utc'] as String),
    );
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }

  Database _ensureDb() {
    if (_db == null || !_db!.isOpen) {
      throw StateError('LocalManifestDatabase is not open. Call init() first.');
    }
    return _db!;
  }
}
