import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:reunitool_mobile/core/models/contracts/contracts.dart';

void main() {
  group('Ticket 1.15: Media Sync and Transcript Shared Contracts', () {
    final fixturesDir = Directory('../../packages/contracts/fixtures/golden');

    String loadFixture(String filename) {
      final file = File('${fixturesDir.path}/$filename');
      if (!file.existsSync()) {
        throw StateError('Fixture file not found at: ${file.path}');
      }
      return file.readAsStringSync();
    }

    test('AC 1: Accepted upload and verified durable receipt are distinct', () {
      // 1. Verify AcceptedUploadReceipt
      final acceptedJson = jsonDecode(loadFixture('accepted_upload_receipt.json')) as Map<String, dynamic>;
      final acceptedReceipt = UploadReceipt.fromJson(acceptedJson);

      expect(acceptedReceipt, isA<AcceptedUploadReceipt>());
      final accepted = acceptedReceipt as AcceptedUploadReceipt;
      expect(accepted.status, 'ACCEPTED');
      expect(accepted.chunkIndex, 1);
      expect(accepted.receivedSha256, isNotEmpty);
      expect(accepted.message, contains('in progress'));

      // 2. Verify VerifiedDurableReceipt
      final verifiedJson = jsonDecode(loadFixture('verified_upload_receipt.json')) as Map<String, dynamic>;
      final verifiedReceipt = UploadReceipt.fromJson(verifiedJson);

      expect(verifiedReceipt, isA<VerifiedDurableReceipt>());
      final verified = verifiedReceipt as VerifiedDurableReceipt;
      expect(verified.status, 'VERIFIED_DURABLE');
      expect(verified.sha256Verified, isTrue);
      expect(verified.etag, isNotEmpty);
      expect(verified.storageKey, contains('reunitool-media'));

      // 3. Types and statuses are strictly distinct
      expect(accepted.status, isNot(equals(verified.status)));
      expect(accepted.runtimeType, isNot(equals(verified.runtimeType)));

      // 4. Round-trip serialization preserves contract structure
      final serializedAccepted = accepted.toJson();
      expect(serializedAccepted['status'], 'ACCEPTED');
      expect(serializedAccepted['receivedSha256'], accepted.receivedSha256);

      final serializedVerified = verified.toJson();
      expect(serializedVerified['status'], 'VERIFIED_DURABLE');
      expect(serializedVerified['sha256Verified'], isTrue);
    });

    test('AC 2: A duplicate chunk index is idempotent', () {
      final json = jsonDecode(loadFixture('duplicate_chunk_idempotent.json')) as Map<String, dynamic>;
      final receipt = UploadReceipt.fromJson(json);

      expect(receipt, isA<VerifiedDurableReceipt>());
      final verified = receipt as VerifiedDurableReceipt;
      expect(verified.status, 'VERIFIED_DURABLE');
      expect(verified.chunkIndex, 0);
      expect(verified.isIdempotentReplay, isTrue);

      final serialized = verified.toJson();
      expect(serialized['isIdempotentReplay'], isTrue);
    });

    test('AC 3: Text-only transcripts omit playable audio', () {
      final json = jsonDecode(loadFixture('text_only_transcript_no_audio.json')) as Map<String, dynamic>;
      final transcript = Transcript.fromJson(json);

      expect(transcript.sourceType, TranscriptSourceType.importedTranscriptOnly);
      expect(transcript.hasAudio, isFalse);
      expect(transcript.mediaAssetId, isNull);
      expect(transcript.segments, isNotEmpty);
      expect(transcript.speakerClusters, isEmpty);

      final serialized = transcript.toJson();
      expect(serialized['hasAudio'], isFalse);
      expect(serialized['sourceType'], 'IMPORTED_TRANSCRIPT_ONLY');
      expect(serialized.containsKey('mediaAssetId'), isFalse);
    });

    test('AC 4: UNKNOWN and OVERLAPPING_SPEECH remain legal', () {
      final json = jsonDecode(loadFixture('uncertain_overlapping_speech_transcript.json')) as Map<String, dynamic>;
      final transcript = Transcript.fromJson(json);

      expect(transcript.isLanguageUncertain, isTrue);
      expect(transcript.segments.length, 2);

      final segUnknown = transcript.segments[0];
      expect(segUnknown.speakerKind, SpeakerKind.unknown);
      expect(segUnknown.speakerClusterId, isNull);
      expect(segUnknown.text, contains('Intervention inaudible'));

      final segOverlap = transcript.segments[1];
      expect(segOverlap.speakerKind, SpeakerKind.overlappingSpeech);
      expect(segOverlap.speakerClusterId, isNull);
      expect(segOverlap.text, contains('Paroles simultanées'));

      // Round-trip serialization
      final serialized = transcript.toJson();
      final segs = serialized['segments'] as List<dynamic>;
      expect(segs[0]['speakerKind'], 'UNKNOWN');
      expect(segs[1]['speakerKind'], 'OVERLAPPING_SPEECH');
    });

    test('Nominal audio transcript with speaker clusters round-trips cleanly', () {
      final json = jsonDecode(loadFixture('audio_transcript_with_speaker_clusters.json')) as Map<String, dynamic>;
      final transcript = Transcript.fromJson(json);

      expect(transcript.hasAudio, isTrue);
      expect(transcript.mediaAssetId, isNotNull);
      expect(transcript.sourceType, TranscriptSourceType.microphoneRecording);
      expect(transcript.speakerClusters.length, 2);
      expect(transcript.segments.length, 2);

      final seg1 = transcript.segments[0];
      expect(seg1.speakerKind, SpeakerKind.identifiedCluster);
      expect(seg1.words, isNotNull);
      expect(seg1.words!.first.word, 'La');
    });

    test('Pending session sync manifest validates chunks order and hash format', () {
      final json = jsonDecode(loadFixture('pending_sync_manifest.json')) as Map<String, dynamic>;
      final manifest = SessionSyncManifest.fromJson(json);

      expect(manifest.overallSyncState, SyncState.syncPending);
      expect(manifest.totalChunks, 2);
      expect(manifest.chunks.length, 2);

      for (var i = 0; i < manifest.chunks.length; i++) {
        final chunk = manifest.chunks[i];
        expect(chunk.chunkIndex, i);
        expect(chunk.sha256, matches(r'^[a-f0-9]{64}$'));
        expect(chunk.durationMs, 60000);
      }
    });

    test('Corrupt chunk error rejection fixture is properly deserialized', () {
      final json = jsonDecode(loadFixture('corrupt_chunk_error.json')) as Map<String, dynamic>;
      final error = CorruptChunkError.fromJson(json);

      expect(error.error, 'CORRUPT_CHUNK_REJECTED');
      expect(error.chunkIndex, 2);
      expect(error.expectedSha256, isNot(equals(error.actualSha256)));
      expect(error.message, contains('checksum mismatch'));
    });

    test('Timeline gap captures OS interruptions, calls, and recovery', () {
      final gap = TimelineGap(
        id: '01923f4b-gap-7000-8000-000000000001',
        sessionId: '01923f4b-1234-7000-8000-000000000001',
        startMs: 45000,
        endMs: 52000,
        reason: GapReason.callIncoming,
        observedAtUtc: DateTime.parse('2026-09-29T19:40:00.000Z'),
      );

      final json = gap.toJson();
      expect(json['reason'], 'CALL_INCOMING');
      expect(json['startMs'], 45000);
      expect(json['endMs'], 52000);

      final parsed = TimelineGap.fromJson(json);
      expect(parsed.reason, GapReason.callIncoming);
      expect(parsed.endMs - parsed.startMs, 7000);
    });
  });
}
