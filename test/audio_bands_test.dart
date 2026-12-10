import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_orb/flutter_orb.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List sine(double hz, {double amplitude = 0.5, int samples = 1024}) {
  final data = ByteData(samples * 2);
  for (var i = 0; i < samples; i++) {
    final value = (sin(2 * pi * hz * i / 16000) * amplitude * 32767).round();
    data.setInt16(i * 2, value, Endian.little);
  }
  return data.buffer.asUint8List();
}

AudioBands bandsOf(double hz) {
  final db = AudioAnalyzer().add(sine(hz)).bandsDb!;
  return AudioBands.fromSpectrum([for (final v in db) VoiceOrbController.normalizeDb(v, -60, -10, 1)]);
}

void main() {
  group('AudioAnalyzer', () {
    test('puts each tone in the matching band', () {
      final low = bandsOf(150);
      expect(low.bass, greaterThan(low.mid + 0.3));
      expect(low.bass, greaterThan(low.treble + 0.3));

      final middle = bandsOf(900);
      expect(middle.mid, greaterThan(middle.bass + 0.3));
      expect(middle.mid, greaterThan(middle.treble + 0.3));

      final high = bandsOf(5000);
      expect(high.treble, greaterThan(high.bass + 0.3));
      expect(high.treble, greaterThan(high.mid + 0.3));
    });

    test('reports the peak level', () {
      expect(AudioAnalyzer().add(sine(500)).peakDb, closeTo(-6.0, 0.1));
      expect(AudioAnalyzer().add(Uint8List(1024)).peakDb, AudioAnalyzer.silenceDb);
    });

    test('has no bands until a window is full', () {
      final analyzer = AudioAnalyzer();
      expect(analyzer.add(sine(500, samples: 256)).bandsDb, isNull);
      expect(analyzer.add(sine(500, samples: 256)).bandsDb, hasLength(AudioBands.spectrumLength));
    });

    test('accepts chunks that split a sample', () {
      final bytes = sine(900);
      final analyzer = AudioAnalyzer();
      analyzer.add(Uint8List.sublistView(bytes, 0, 333));
      final split = analyzer.add(Uint8List.sublistView(bytes, 333));
      expect(split.bandsDb, AudioAnalyzer().add(bytes).bandsDb);
    });
  });

  group('VoiceOrbController smoothing', () {
    test('does not depend on the frame rate', () {
      final slow = VoiceOrbController()..setManualEnergy(1.0);
      final fast = VoiceOrbController()..setManualEnergy(1.0);
      for (var i = 0; i < 6; i++) {
        slow.tick(1 / 60);
      }
      for (var i = 0; i < 12; i++) {
        fast.tick(1 / 120);
      }
      expect(fast.energy, closeTo(slow.energy, 1e-9));
    });

    test('falls more slowly than it rises', () {
      final controller = VoiceOrbController()..setManualEnergy(1.0);
      controller.tick(1 / 60);
      final rise = controller.energy;
      for (var i = 0; i < 200; i++) {
        controller.tick(1 / 60);
      }
      final peak = controller.energy;
      controller.setManualEnergy(0.0);
      controller.tick(1 / 60);
      expect(peak - controller.energy, lessThan(rise));
    });
  });

  group('OrbState', () {
    void run(VoiceOrbController controller, double seconds) {
      for (var t = 0.0; t < seconds; t += 1 / 60) {
        controller.tick(1 / 60);
      }
    }

    test('idle and thinking ignore the input', () {
      final controller = VoiceOrbController()..setManualEnergy(1.0);
      controller.state = OrbState.idle;
      run(controller, 2);
      expect(controller.energy, lessThan(0.15));
      controller.state = OrbState.thinking;
      run(controller, 2);
      expect(controller.energy, inInclusiveRange(0.1, 0.4));
      expect(controller.bands.spectrum, isNotNull);
    });

    test('speaking is simulated until the app feeds it', () {
      final controller = VoiceOrbController()..state = OrbState.speaking;
      run(controller, 1);
      expect(controller.energy, greaterThan(0));
      controller.setManualBands(const AudioBands(bass: 0.9, mid: 0.2, treble: 0.1));
      run(controller, 3);
      expect(controller.bands.bass, closeTo(0.9, 0.01));
      expect(controller.bands.treble, closeTo(0.1, 0.01));
    });

    test('changing state notifies once', () {
      var notifications = 0;
      final controller = VoiceOrbController()..addListener(() => notifications++);
      controller.state = OrbState.thinking;
      controller.state = OrbState.thinking;
      expect(notifications, 1);
    });
  });
}
