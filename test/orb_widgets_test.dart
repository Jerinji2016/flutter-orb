import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_orb/flutter_orb.dart';
import 'package:flutter_orb/src/widgets/internal/orb_spinner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';

/// Recorder that grants or refuses access and streams what the test adds.
class _FakeRecorder implements AudioRecorder {
  final bool granted;
  final bool failsToStart;
  final audio = StreamController<Uint8List>();
  int stopCalls = 0;

  _FakeRecorder({this.granted = true, this.failsToStart = false});

  @override
  Future<bool> hasPermission({bool request = true}) async => granted;

  @override
  Future<Stream<Uint8List>> startStream(RecordConfig config) async {
    if (failsToStart) throw Exception('no microphone');
    return audio.stream;
  }

  @override
  Future<String?> stop() async {
    stopCalls++;
    return null;
  }

  @override
  Future<bool> isRecording() async => true;

  @override
  Future<void> dispose() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Uint8List _tone(double hz) {
  final data = ByteData(2048);
  for (var i = 0; i < 1024; i++) {
    data.setInt16(i * 2, (sin(2 * pi * hz * i / 16000) * 16000).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}

Widget _host(Widget child) => MaterialApp(home: Center(child: SizedBox(width: 200, height: 200, child: child)));

typedef _Builder = Widget Function({
  double? audioEnergy,
  VoiceOrbController? controller,
  String? asset,
  double? size,
  WidgetBuilder? loading,
  Widget Function(BuildContext, Object, StackTrace?)? error,
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('VoiceOrbController live capture', () {
    test('turns the audio stream into energy and bands', () async {
      final recorder = _FakeRecorder();
      final controller = VoiceOrbController(audioRecorder: recorder);
      expect(await controller.start(), isTrue);
      expect(controller.isListening, isTrue);

      recorder.audio.add(_tone(150));
      await pumpEventQueue();
      controller.tick(1 / 60);

      expect(controller.currentDb, closeTo(-6.2, 0.2));
      expect(controller.targetEnergy, greaterThan(0.8));
      expect(controller.bands.bass, greaterThan(controller.bands.treble));

      recorder.audio.addError(Exception('unplugged'));
      await pumpEventQueue();

      await controller.stop();
      expect(controller.isListening, isFalse);
      expect(controller.targetEnergy, 0);
      expect(recorder.stopCalls, 1);
      controller.dispose();
    });

    test('reports a recorder that fails to start', () async {
      final controller = VoiceOrbController(audioRecorder: _FakeRecorder(failsToStart: true));
      expect(await controller.start(), isFalse);
      expect(controller.isListening, isFalse);
      controller.dispose();
    });
  });

  group('OrbShaderLoader', () {
    testWidgets('loads each shader once', (tester) async {
      await tester.runAsync(() async {
        OrbShaderLoader.clearCache();
        final first = OrbShaderLoader.load();
        final second = OrbShaderLoader.load();
        expect(identical(await first, await second), isTrue);
        await OrbShaderLoader.preloadAll();
        expect(identical(await OrbShaderLoader.load(), await first), isTrue);
        await expectLater(OrbShaderLoader.loadPath('shaders/missing.frag'), throwsA(anything));
      });
    });
  });

  final builders = <String, _Builder>{
    'LiquidOrb': ({audioEnergy, controller, asset, size, loading, error}) => LiquidOrb(
        audioEnergy: audioEnergy,
        energyListenable: controller,
        customShaderAsset: asset,
        width: size,
        loadingBuilder: loading,
        errorBuilder: error),
    'WireframeOrb': ({audioEnergy, controller, asset, size, loading, error}) => WireframeOrb(
        audioEnergy: audioEnergy,
        energyListenable: controller,
        customShaderAsset: asset,
        width: size,
        loadingBuilder: loading,
        errorBuilder: error),
    'SpectrumOrb': ({audioEnergy, controller, asset, size, loading, error}) => SpectrumOrb(
        audioEnergy: audioEnergy,
        energyListenable: controller,
        customShaderAsset: asset,
        width: size,
        loadingBuilder: loading,
        errorBuilder: error),
    'SiriOrb': ({audioEnergy, controller, asset, size, loading, error}) => SiriOrb(
        audioEnergy: audioEnergy,
        energyListenable: controller,
        customShaderAsset: asset,
        width: size,
        loadingBuilder: loading,
        errorBuilder: error),
  };

  builders.forEach((name, build) {
    testWidgets('$name draws with its shader and follows its input', (tester) async {
      await tester.runAsync(OrbShaderLoader.preloadAll);
      final controller = VoiceOrbController()..setManualEnergy(0.6);

      await tester.pumpWidget(_host(build(controller: controller, size: 150)));
      await tester.pump();
      controller.tick(0.1);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(OrbSpinner), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(_host(build(audioEnergy: 0.4)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      controller.dispose();
    });

    testWidgets('$name shows a spinner by default while loading', (tester) async {
      await tester.pumpWidget(_host(build(asset: 'shaders/never_loaded.frag')));
      expect(find.byType(OrbSpinner), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('$name shows loading and then the error for a missing shader', (tester) async {
      await tester.pumpWidget(_host(build(asset: 'shaders/missing.frag', loading: (_) => const Text('loading'))));
      expect(find.text('loading'), findsOneWidget);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
      expect(find.textContaining('Failed to load shader'), findsOneWidget);

      await tester.pumpWidget(_host(build(asset: 'shaders/missing.frag', error: (_, __, ___) => const Text('oops'))));
      expect(find.text('oops'), findsOneWidget);
    });
  });

  group('AudioReactiveOrb', () {
    const orbs = <Widget Function(VoiceOrbController)>[
      _particle,
      _liquid,
      _wireframe,
      _spectrum,
      _waveMesh,
      _constellation,
      _siri,
    ];

    testWidgets('builds every visualizer and falls back to simulation', (tester) async {
      await tester.runAsync(OrbShaderLoader.preloadAll);
      for (final orb in orbs) {
        final controller = VoiceOrbController(audioRecorder: _FakeRecorder(granted: false));
        await tester.pumpWidget(_host(orb(controller)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(controller.isSimulated, isTrue);
        expect(controller.energy, greaterThan(0));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        controller.dispose();
      }
    });

    testWidgets('can ask for permission instead', (tester) async {
      final controller = VoiceOrbController(audioRecorder: _FakeRecorder(granted: false));
      await tester.pumpWidget(_host(AudioReactiveOrb(
        controller: controller,
        fallbackToSimulation: false,
        permissionDeniedBuilder: (_, request) => TextButton(onPressed: request, child: const Text('allow')),
      )));
      await tester.pump();
      await tester.tap(find.text('allow'));
      await tester.pump();
      expect(controller.hasPermission, isFalse);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });
  });

  test('painters repaint when only the bands change', () async {
    final spectrum = List.filled(AudioBands.spectrumLength, 0.5);
    final bands = AudioBands.fromSpectrum(spectrum);
    SiriOrbPainter siri(AudioBands? b) =>
        SiriOrbPainter(time: 0, audioEnergy: 0.5, bands: b, style: const SiriOrbStyle());
    WaveMeshPainter wave(AudioBands? b) =>
        WaveMeshPainter(time: 0, audioEnergy: 0.5, bands: b, style: const WaveMeshOrbStyle());

    expect(siri(bands).shouldRepaint(siri(null)), isTrue);
    expect(siri(bands).shouldRepaint(siri(bands)), isFalse);
    expect(wave(bands).shouldRepaint(wave(null)), isTrue);

    // The canvas fallback used when no shader is given.
    final recorder = PictureRecorder();
    siri(bands).paint(Canvas(recorder), const Size(100, 100));
    recorder.endRecording().dispose();
  });
}

Widget _particle(VoiceOrbController c) => AudioReactiveOrb.particle(controller: c);
Widget _liquid(VoiceOrbController c) => AudioReactiveOrb.liquid(controller: c);
Widget _wireframe(VoiceOrbController c) => AudioReactiveOrb.wireframe(controller: c);
Widget _spectrum(VoiceOrbController c) => AudioReactiveOrb.spectrum(controller: c);
Widget _waveMesh(VoiceOrbController c) => AudioReactiveOrb.waveMesh(controller: c);
Widget _constellation(VoiceOrbController c) => AudioReactiveOrb.constellation(controller: c);
Widget _siri(VoiceOrbController c) => AudioReactiveOrb.siri(controller: c);
