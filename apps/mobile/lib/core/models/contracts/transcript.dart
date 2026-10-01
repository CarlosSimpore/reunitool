import 'timeline.dart';

enum SpeakerKind {
  identifiedCluster,
  unknown,           // AC 4: UNKNOWN remains legal
  overlappingSpeech; // AC 4: OVERLAPPING_SPEECH remains legal

  static SpeakerKind fromString(String val) {
    switch (val) {
      case 'IDENTIFIED_CLUSTER':
        return SpeakerKind.identifiedCluster;
      case 'UNKNOWN':
        return SpeakerKind.unknown;
      case 'OVERLAPPING_SPEECH':
      default:
        return SpeakerKind.overlappingSpeech;
    }
  }

  String toContractString() {
    switch (this) {
      case SpeakerKind.identifiedCluster:
        return 'IDENTIFIED_CLUSTER';
      case SpeakerKind.unknown:
        return 'UNKNOWN';
      case SpeakerKind.overlappingSpeech:
        return 'OVERLAPPING_SPEECH';
    }
  }
}

enum TranscriptSourceType {
  microphoneRecording,
  importedAudio,
  importedTranscriptOnly; // AC 3: Text-only transcripts omit playable audio

  static TranscriptSourceType fromString(String val) {
    switch (val) {
      case 'MICROPHONE_RECORDING':
        return TranscriptSourceType.microphoneRecording;
      case 'IMPORTED_AUDIO':
        return TranscriptSourceType.importedAudio;
      case 'IMPORTED_TRANSCRIPT_ONLY':
      default:
        return TranscriptSourceType.importedTranscriptOnly;
    }
  }

  String toContractString() {
    switch (this) {
      case TranscriptSourceType.microphoneRecording:
        return 'MICROPHONE_RECORDING';
      case TranscriptSourceType.importedAudio:
        return 'IMPORTED_AUDIO';
      case TranscriptSourceType.importedTranscriptOnly:
        return 'IMPORTED_TRANSCRIPT_ONLY';
    }
  }
}

class TranscriptWord {
  final String word;
  final int startMs;
  final int endMs;
  final double confidence;

  const TranscriptWord({
    required this.word,
    required this.startMs,
    required this.endMs,
    required this.confidence,
  });

  factory TranscriptWord.fromJson(Map<String, dynamic> json) {
    return TranscriptWord(
      word: json['word'] as String,
      startMs: json['startMs'] as int,
      endMs: json['endMs'] as int,
      confidence: (json['confidence'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'word': word,
      'startMs': startMs,
      'endMs': endMs,
      'confidence': confidence,
    };
  }
}

class TranscriptSegment {
  final String id;
  final String transcriptId;
  final int segmentIndex;
  final TimeRange timeRange;
  final SpeakerKind speakerKind;
  final String? speakerClusterId;
  final String text;
  final double confidenceScore;
  final List<TranscriptWord>? words;

  const TranscriptSegment({
    required this.id,
    required this.transcriptId,
    required this.segmentIndex,
    required this.timeRange,
    required this.speakerKind,
    this.speakerClusterId,
    required this.text,
    required this.confidenceScore,
    this.words,
  });

  factory TranscriptSegment.fromJson(Map<String, dynamic> json) {
    return TranscriptSegment(
      id: json['id'] as String,
      transcriptId: json['transcriptId'] as String,
      segmentIndex: json['segmentIndex'] as int,
      timeRange: TimeRange.fromJson(json['timeRange'] as Map<String, dynamic>),
      speakerKind: SpeakerKind.fromString(json['speakerKind'] as String),
      speakerClusterId: json['speakerClusterId'] as String?,
      text: json['text'] as String,
      confidenceScore: (json['confidenceScore'] as num).toDouble(),
      words: json['words'] != null
          ? (json['words'] as List<dynamic>)
              .map((w) => TranscriptWord.fromJson(w as Map<String, dynamic>))
              .toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'transcriptId': transcriptId,
      'segmentIndex': segmentIndex,
      'timeRange': timeRange.toJson(),
      'speakerKind': speakerKind.toContractString(),
      if (speakerClusterId != null) 'speakerClusterId': speakerClusterId,
      'text': text,
      'confidenceScore': confidenceScore,
      if (words != null) 'words': words!.map((w) => w.toJson()).toList(),
    };
  }
}

class SpeakerCluster {
  final String id;
  final String clusterLabel;
  final String? assignedParticipantId;
  final bool isAnonymous;
  final int totalSpokenDurationMs;

  const SpeakerCluster({
    required this.id,
    required this.clusterLabel,
    this.assignedParticipantId,
    required this.isAnonymous,
    required this.totalSpokenDurationMs,
  });

  factory SpeakerCluster.fromJson(Map<String, dynamic> json) {
    return SpeakerCluster(
      id: json['id'] as String,
      clusterLabel: json['clusterLabel'] as String,
      assignedParticipantId: json['assignedParticipantId'] as String?,
      isAnonymous: json['isAnonymous'] as bool,
      totalSpokenDurationMs: json['totalSpokenDurationMs'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'clusterLabel': clusterLabel,
      if (assignedParticipantId != null) 'assignedParticipantId': assignedParticipantId,
      'isAnonymous': isAnonymous,
      'totalSpokenDurationMs': totalSpokenDurationMs,
    };
  }
}

class Transcript {
  final String id;
  final String meetingId;
  final String sessionId;
  final String captureSourceId;
  final TranscriptSourceType sourceType;
  final bool hasAudio; // AC 3: Text-only transcripts omit playable audio
  final String? mediaAssetId;
  final String language;
  final bool isLanguageUncertain;
  final List<TranscriptSegment> segments;
  final List<SpeakerCluster> speakerClusters;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;

  const Transcript({
    required this.id,
    required this.meetingId,
    required this.sessionId,
    required this.captureSourceId,
    required this.sourceType,
    required this.hasAudio,
    this.mediaAssetId,
    required this.language,
    this.isLanguageUncertain = false,
    required this.segments,
    required this.speakerClusters,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  factory Transcript.fromJson(Map<String, dynamic> json) {
    return Transcript(
      id: json['id'] as String,
      meetingId: json['meetingId'] as String,
      sessionId: json['sessionId'] as String,
      captureSourceId: json['captureSourceId'] as String,
      sourceType: TranscriptSourceType.fromString(json['sourceType'] as String),
      hasAudio: json['hasAudio'] as bool,
      mediaAssetId: json['mediaAssetId'] as String?,
      language: json['language'] as String,
      isLanguageUncertain: json['isLanguageUncertain'] as bool? ?? false,
      segments: (json['segments'] as List<dynamic>)
          .map((s) => TranscriptSegment.fromJson(s as Map<String, dynamic>))
          .toList(),
      speakerClusters: (json['speakerClusters'] as List<dynamic>)
          .map((c) => SpeakerCluster.fromJson(c as Map<String, dynamic>))
          .toList(),
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
      updatedAtUtc: DateTime.parse(json['updatedAtUtc'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'meetingId': meetingId,
      'sessionId': sessionId,
      'captureSourceId': captureSourceId,
      'sourceType': sourceType.toContractString(),
      'hasAudio': hasAudio,
      if (mediaAssetId != null) 'mediaAssetId': mediaAssetId,
      'language': language,
      'isLanguageUncertain': isLanguageUncertain,
      'segments': segments.map((s) => s.toJson()).toList(),
      'speakerClusters': speakerClusters.map((c) => c.toJson()).toList(),
      'createdAtUtc': createdAtUtc.toIso8601String(),
      'updatedAtUtc': updatedAtUtc.toIso8601String(),
    };
  }
}
