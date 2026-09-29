import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:record/record.dart';
import '../models/contracts/timeline.dart';

/// Event representing a hardware or OS audio interruption transition.
class AudioInterruptionEvent {
  final GapReason reason;
  final bool isResumed;
  final DateTime timestamp;

  const AudioInterruptionEvent({
    required this.reason,
    this.isResumed = false,
    required this.timestamp,
  });
}

abstract class AudioCaptureDevice {
  Future<bool> hasPermission();
  Future<void> start({required String path});
  Future<String?> stop();
  Future<void> pause();
  Future<void> resume();
  Future<bool> isRecording();
  Future<void> dispose();

  /// Stream of system interruptions and resumptions observed by the audio layer
  Stream<AudioInterruptionEvent> get onInterruption;
}

/// Real hardware audio capture device using package:record.
class RealAudioCaptureDevice implements AudioCaptureDevice {
  final AudioRecorder _recorder = AudioRecorder();
  final StreamController<AudioInterruptionEvent> _interruptionController =
      StreamController<AudioInterruptionEvent>.broadcast();

  @override
  Stream<AudioInterruptionEvent> get onInterruption => _interruptionController.stream;

  @override
  Future<bool> hasPermission() async {
    return await _recorder.hasPermission();
  }

  @override
  Future<void> start({required String path}) async {
    final config = const RecordConfig(
      encoder: AudioEncoder.aacLc,
      bitRate: 128000,
      sampleRate: 44100,
      numChannels: 1,
    );
    await _recorder.start(config, path: path);
  }

  @override
  Future<String?> stop() async {
    return await _recorder.stop();
  }

  @override
  Future<void> pause() async {
    await _recorder.pause();
  }

  @override
  Future<void> resume() async {
    await _recorder.resume();
  }

  @override
  Future<bool> isRecording() async {
    return await _recorder.isRecording();
  }

  @override
  Future<void> dispose() async {
    await _interruptionController.close();
    await _recorder.dispose();
  }
}

/// Simulated audio device for automated deterministic verification of resilience,
/// chunking, interruptions, and crash scenarios in tests and desktop environments.
class SimulatedAudioDevice implements AudioCaptureDevice {
  bool _recording = false;
  bool _paused = false;
  bool _isInterrupted = false;
  String? _currentPath;
  Timer? _byteWriterTimer;
  int _bytesWritten = 0;
  bool permissionGranted = true;

  final StreamController<AudioInterruptionEvent> _interruptionController =
      StreamController<AudioInterruptionEvent>.broadcast();

  int get bytesWritten => _bytesWritten;
  bool get isInterrupted => _isInterrupted;

  @override
  Stream<AudioInterruptionEvent> get onInterruption => _interruptionController.stream;

  @override
  Future<bool> hasPermission() async {
    return permissionGranted;
  }

  @override
  Future<void> start({required String path}) async {
    _currentPath = path;
    _recording = true;
    _paused = false;
    _isInterrupted = false;
    _bytesWritten = 0;

    final file = File(path);
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    // Write an initial realistic audio container header (synthetic PCM/AAC)
    await file.writeAsBytes(Uint8List.fromList([0xFF, 0xF1, 0x50, 0x80]), flush: true);
    _bytesWritten += 4;

    _byteWriterTimer?.cancel();
    _byteWriterTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_recording && !_paused && !_isInterrupted && _currentPath != null) {
        final f = File(_currentPath!);
        if (f.existsSync()) {
          // Simulate 16KB/s audio stream
          final chunk = Uint8List(1600);
          f.writeAsBytesSync(chunk, mode: FileMode.append, flush: true);
          _bytesWritten += chunk.length;
        }
      }
    });
  }

  @override
  Future<String?> stop() async {
    _byteWriterTimer?.cancel();
    _byteWriterTimer = null;
    _recording = false;
    _paused = false;
    final path = _currentPath;
    _currentPath = null;
    return path;
  }

  @override
  Future<void> pause() async {
    _paused = true;
  }

  @override
  Future<void> resume() async {
    _paused = false;
  }

  @override
  Future<bool> isRecording() async {
    return _recording && !_paused && !_isInterrupted;
  }

  /// Simulates an OS / hardware interruption (phone call, screen lock, audio focus loss, alarm, permission revocation)
  void simulateInterruption(GapReason reason) {
    if (!_recording || _isInterrupted) return;
    _isInterrupted = true;
    if (reason == GapReason.permissionRevoked) {
      permissionGranted = false;
    }
    _interruptionController.add(
      AudioInterruptionEvent(
        reason: reason,
        isResumed: false,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Simulates resumption after an interruption has concluded
  void simulateResume([GapReason reason = GapReason.osInterruption]) {
    if (!_isInterrupted) return;
    _isInterrupted = false;
    _interruptionController.add(
      AudioInterruptionEvent(
        reason: reason,
        isResumed: true,
        timestamp: DateTime.now(),
      ),
    );
  }

  // Convenience methods for deterministic testing
  void simulateIncomingCall() => simulateInterruption(GapReason.callIncoming);
  void simulateAudioFocusLoss() => simulateInterruption(GapReason.audioFocusLoss);
  void simulateScreenLock() => simulateInterruption(GapReason.screenLockOemSleep);
  void simulatePermissionRevoked() => simulateInterruption(GapReason.permissionRevoked);
  void simulatePriorityAlarm() => simulateInterruption(GapReason.priorityAlarm);

  @override
  Future<void> dispose() async {
    _byteWriterTimer?.cancel();
    _recording = false;
    _isInterrupted = false;
    await _interruptionController.close();
  }
}
