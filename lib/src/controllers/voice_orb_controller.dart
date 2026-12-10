import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import '../math/audio_analyzer.dart';
import '../models/audio_bands.dart';

/// Simulation modes when microphone input is disabled or unavailable.
enum SimulationMode {
  /// Simulates natural conversational speaking cadence with pauses and burst energy.
  speech,

  /// Continuous rhythmic pulsing.
  pulse,

  /// Smooth sinusoidal breathing wave.
  sine,

  /// Subtle idle resting state.
  idle,
}

/// What a voice assistant is doing, which decides how the orb moves.
enum OrbState {
  /// Waiting. A slow, faint breathing that ignores audio.
  idle,

  /// Following the microphone or the simulation. This is the default.
  listening,

  /// Working on an answer. A sweep from bass to treble that ignores audio.
  thinking,

  /// Talking. Follows [VoiceOrbController.setManualEnergy] or
  /// [VoiceOrbController.setManualBands] when fed, and simulated speech if not.
  speaking,
}

/// Controller responsible for audio capture, amplitude polling, decibel normalization,
/// exponential smoothing (EMA), and synthetic audio simulation.
class VoiceOrbController extends ChangeNotifier implements ValueListenable<double>, AudioBandsSource {
  AudioRecorder? _audioRecorder;
  AudioRecorder get _recorder => _audioRecorder ??= AudioRecorder();
  StreamSubscription<Uint8List>? _audioSub;

  /// Minimum noise floor threshold in dBFS (default: -55.0 dB).
  double minDb;

  /// Maximum peak ceiling threshold in dBFS (default: -5.0 dB).
  double maxDb;

  /// How fast the energy rises, as the share of the remaining distance covered
  /// in 1/60 s [0.0 - 1.0] (default: 0.35). Higher values react faster.
  double smoothingFactor;

  /// How fast the energy falls, on the same scale as [smoothingFactor].
  /// Defaults to 40% of it, so that peaks rise quickly and settle slowly.
  double? releaseFactor;

  /// Exponential power curve applied to normalized amplitude for dynamic punch (default: 1.5).
  double powerBoost;

  /// No longer used: audio now arrives as a stream.
  final Duration pollingInterval;

  bool _isListening = false;
  bool _hasPermission = false;
  bool _isSimulated = false;
  bool _isDisposed = false;
  SimulationMode _simulationMode = SimulationMode.speech;

  double _currentDb = -160.0;
  double _targetEnergy = 0.0;
  double _smoothedEnergy = 0.0;
  double _simulatedTime = 0.0;

  OrbState _state = OrbState.listening;
  double _stateTime = 0.0;
  AudioBands _targetBands = const AudioBands.flat(0);
  AudioBands _bands = const AudioBands.flat(0);

  // Energy or bands fed by the app while [OrbState.speaking].
  double? _spokenEnergy;
  AudioBands? _spokenBands;

  VoiceOrbController({
    AudioRecorder? audioRecorder,
    this.minDb = -55.0,
    this.maxDb = -5.0,
    this.smoothingFactor = 0.35,
    this.releaseFactor,
    this.powerBoost = 1.5,
    this.pollingInterval = const Duration(milliseconds: 16),
    bool autoStart = false,
  }) : _audioRecorder = audioRecorder {
    if (autoStart) {
      start();
    }
  }

  /// The current smoothed audio energy in the range [0.0, 1.0].
  @override
  double get value => _smoothedEnergy;

  /// The current smoothed audio energy in the range [0.0, 1.0].
  double get energy => _smoothedEnergy;

  /// The smoothed audio energy split by frequency.
  @override
  AudioBands get bands => _bands;

  /// What the assistant is doing. Changes blend smoothly.
  OrbState get state => _state;

  set state(OrbState value) {
    if (value == _state) return;
    _state = value;
    _stateTime = 0.0;
    _spokenEnergy = null;
    _spokenBands = null;
    notifyListeners();
  }

  /// The un-smoothed target energy [0.0, 1.0].
  double get targetEnergy => _targetEnergy;

  /// The latest raw microphone decibels (dBFS).
  double get currentDb => _currentDb;

  /// Whether the controller is actively capturing microphone input or simulating.
  bool get isListening => _isListening;

  /// Whether microphone permission has been granted.
  bool get hasPermission => _hasPermission;

  /// Whether simulation mode is enabled.
  bool get isSimulated => _isSimulated;

  /// The active simulation mode.
  SimulationMode get simulationMode => _simulationMode;

  set simulationMode(SimulationMode mode) {
    _simulationMode = mode;
    notifyListeners();
  }

  /// Request permission and begin capturing microphone input.
  Future<bool> start() async {
    if (_isSimulated) {
      _isListening = true;
      notifyListeners();
      return true;
    }

    try {
      _hasPermission = await _recorder.hasPermission();
      // The controller may be disposed while a permission prompt is open.
      if (_isDisposed) return false;
      if (!_hasPermission) {
        notifyListeners();
        return false;
      }

      final audio = await _recorder.startStream(
        const RecordConfig(encoder: AudioEncoder.pcm16bits, sampleRate: 16000, numChannels: 1),
      );
      if (_isDisposed) return false;

      final analyzer = AudioAnalyzer(sampleRate: 16000, bandCount: AudioBands.spectrumLength);
      _audioSub?.cancel();
      _audioSub = audio.listen(
        (bytes) => _onAudio(analyzer.add(bytes)),
        onError: (Object e) => debugPrint('[VoiceOrbController] Audio stream error: $e'),
      );

      _isListening = true;
      notifyListeners();
      return true;
    } catch (e) {
      if (_isDisposed) return false;
      debugPrint('[VoiceOrbController] Failed to start audio recorder: $e');
      _isListening = false;
      notifyListeners();
      return false;
    }
  }

  /// Stop capturing microphone input.
  Future<void> stop() async {
    _audioSub?.cancel();
    _audioSub = null;
    try {
      if (_audioRecorder != null && await _audioRecorder!.isRecording()) {
        await _audioRecorder!.stop();
      }
    } catch (_) {}
    if (_isDisposed) return;
    _isListening = false;
    _targetEnergy = 0.0;
    _targetBands = const AudioBands.flat(0);
    notifyListeners();
  }

  /// Toggles simulation mode on or off.
  void setSimulated(bool enabled, {SimulationMode mode = SimulationMode.speech}) {
    _isSimulated = enabled;
    _simulationMode = mode;
    if (enabled) {
      _audioSub?.cancel();
      _audioSub = null;
      if (_audioRecorder != null) {
        try {
          _audioRecorder!.stop();
        } catch (_) {}
      }
      _isListening = true;
    } else {
      _isListening = false;
    }
    notifyListeners();
  }

  void _onAudio(AudioFrame frame) {
    _currentDb = frame.peakDb;
    _targetEnergy = normalizeDb(frame.peakDb, minDb, maxDb, powerBoost);
    final bandsDb = frame.bandsDb;
    // A single band holds only part of the signal, so its range sits lower.
    _targetBands = bandsDb == null
        ? AudioBands.flat(_targetEnergy)
        : AudioBands.fromSpectrum(
            [for (final db in bandsDb) normalizeDb(db, minDb - 10, maxDb - 10, powerBoost)],
          );
  }

  /// Advances the smoothing animation and simulation time step.
  /// Call this per animation frame (e.g. from ticker) with the seconds elapsed.
  void tick(double dt) {
    _stateTime += dt;

    final double energy;
    final AudioBands bands;
    switch (_state) {
      case OrbState.idle:
        energy = 0.05 + 0.04 * sin(_stateTime * 1.4);
        bands = AudioBands.flat(energy);
      case OrbState.thinking:
        energy = 0.24 + 0.06 * sin(_stateTime * 4.0);
        bands = _thinkingBands(_stateTime);
      case OrbState.speaking:
        if (_spokenEnergy != null) {
          energy = _spokenEnergy!;
          bands = _spokenBands ?? AudioBands.flat(energy);
        } else {
          energy = _calculateSimulatedEnergy(_stateTime, SimulationMode.speech);
          bands = _simulatedBands(_stateTime, energy);
        }
      case OrbState.listening:
        if (_isSimulated && _isListening) {
          _simulatedTime += dt;
          _targetEnergy = _calculateSimulatedEnergy(_simulatedTime, _simulationMode);
          _targetBands = _simulatedBands(_simulatedTime, _targetEnergy);
          _currentDb = minDb + _targetEnergy * (maxDb - minDb);
        }
        energy = _targetEnergy;
        bands = _targetBands;
    }

    _smoothedEnergy = _smooth(_smoothedEnergy, energy, dt);

    // Flat bands carry no spectrum, so one is only kept while there is a source.
    final target = bands.spectrum;
    final previous = _bands.spectrum;
    _bands = AudioBands(
      bass: _smooth(_bands.bass, bands.bass, dt),
      mid: _smooth(_bands.mid, bands.mid, dt),
      treble: _smooth(_bands.treble, bands.treble, dt),
      spectrum:
          target == null ? null : List.generate(target.length, (i) => _smooth(previous?[i] ?? 0.0, target[i], dt)),
    );

    notifyListeners();
  }

  /// Moves [value] towards [target], independently of the frame rate.
  double _smooth(double value, double target, double dt) {
    final attack = smoothingFactor.clamp(0.01, 1.0);
    final factor = target > value ? attack : (releaseFactor ?? attack * 0.4).clamp(0.01, 1.0);
    final next = value + (target - value) * (1.0 - pow(1.0 - factor, dt * 60.0));
    // Minor threshold cutoff for absolute silence
    return next < 0.0001 ? 0.0 : next;
  }

  AudioBands _simulatedBands(double t, double energy) {
    // Each band peaks at its own moment, around the overall energy.
    double band(double position) {
      final ripple = 0.65 + 0.35 * sin(t * (2.0 + position * 9.0) + position * 11.0);
      return (energy * ripple * (1.25 - 0.4 * position)).clamp(0.0, 1.0);
    }

    return AudioBands.fromSpectrum(
      List.generate(AudioBands.spectrumLength, (i) => band(i / (AudioBands.spectrumLength - 1))),
    );
  }

  AudioBands _thinkingBands(double t) {
    // A bump that travels from the lowest band to the highest and back.
    final centre = (0.5 - 0.5 * cos(t * 2.4)) * (AudioBands.spectrumLength - 1);
    return AudioBands.fromSpectrum(List.generate(AudioBands.spectrumLength, (i) {
      final distance = (i - centre) / 2.5;
      return 0.1 + 0.45 * exp(-distance * distance);
    }));
  }

  /// Directly feed an external audio energy value [0.0 - 1.0] (useful for custom audio pipelines or TTS).
  void setManualEnergy(double target) {
    final energy = target.clamp(0.0, 1.0);
    if (_state == OrbState.speaking) {
      _spokenEnergy = energy;
      _spokenBands = null;
    } else {
      _targetEnergy = energy;
      _targetBands = AudioBands.flat(energy);
    }
  }

  /// Like [setManualEnergy], for a source that knows its frequency content.
  void setManualBands(AudioBands bands) {
    final energy = max(bands.bass, max(bands.mid, bands.treble)).clamp(0.0, 1.0);
    if (_state == OrbState.speaking) {
      _spokenEnergy = energy;
      _spokenBands = bands;
    } else {
      _targetEnergy = energy;
      _targetBands = bands;
    }
  }

  /// Utility to normalize a decibel value into [0.0, 1.0] with exponential curve.
  static double normalizeDb(double db, double minDb, double maxDb, double power) {
    final clamped = db.clamp(minDb, maxDb);
    final normalized = (clamped - minDb) / (maxDb - minDb);
    return pow(normalized, power).toDouble().clamp(0.0, 1.0);
  }

  double _calculateSimulatedEnergy(double t, SimulationMode mode) {
    switch (mode) {
      case SimulationMode.speech:
        // Cadence with syllables, voice stress bursts, and natural conversational gaps
        final burst1 = max(0.0, sin(t * 3.5));
        final burst2 = max(0.0, sin(t * 7.2 + 1.2));
        final envelope = max(0.0, sin(t * 0.9)); // phrasing pause
        final energy = (burst1 * 0.7 + burst2 * 0.5) * envelope;
        return pow(energy.clamp(0.0, 1.0), 1.2).toDouble();

      case SimulationMode.pulse:
        return (sin(t * 5.0) * 0.5 + 0.5);

      case SimulationMode.sine:
        return (sin(t * 2.0) * 0.5 + 0.5) * 0.6;

      case SimulationMode.idle:
        return (sin(t * 1.2) * 0.1 + 0.15);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _audioSub?.cancel();
    _audioRecorder?.dispose();
    super.dispose();
  }
}
