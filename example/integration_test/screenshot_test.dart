import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:voice_orb_example/main.dart' as app;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  group('Multi-Shader Visualizer Screenshot Generator', () {
    testWidgets('Capture all 5 visualizer widgets and presets',
        (WidgetTester tester) async {
      // 1. Ignore benign layout overflow errors during screenshot runs
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        if (details.exceptionAsString().contains('overflowed')) {
          debugPrint(
              'Ignored layout overflow error: ${details.exceptionAsString()}');
          return;
        }
        originalOnError?.call(details);
      };

      // 2. Start the example application
      app.main();

      // Wait 2.0 seconds for initial compilation and simulation start
      await tester.pump(const Duration(milliseconds: 2000));

      // Render the layer tree to a PNG and hand it to the test driver.
      // binding.takeScreenshot() is avoided: on Android it requires
      // convertFlutterSurfaceToImage(), after which pump() never returns.
      Future<void> takeScreenshot(String name) async {
        // Simulated speech has pauses, where the orb is at rest.
        // Wait for a loud moment so that the audio reaction shows.
        final readout = find.textContaining('dBFS');
        int level() => int.parse(RegExp(r'(\d+)%')
            .firstMatch(tester.widget<Text>(readout).data!)!
            .group(1)!);
        for (int step = 0; step < 300 && level() < 55; step++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(level(), greaterThanOrEqualTo(55), reason: 'no loud moment');
        await tester.pump();

        final view = tester.binding.renderViews.first;
        // ignore: invalid_use_of_protected_member
        final layer = view.layer! as OffsetLayer;
        final image = await layer.toImage(view.paintBounds);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();

        // Same report format as binding.takeScreenshot().
        binding.reportData ??= <String, dynamic>{};
        final shots = binding.reportData!
            .putIfAbsent('screenshots', () => <dynamic>[]) as List<dynamic>;
        shots.add(<String, dynamic>{
          'screenshotName': name,
          'bytes': data!.buffer.asUint8List()
        });
      }

      // The emulator microphone is silent, so use simulated speech instead.
      await tester.tap(find.byKey(const ValueKey('btn_mode_toggle')));
      await tester.pump(const Duration(milliseconds: 500));

      // Helper to select visualizer mode
      Future<void> selectMode(String modeTitle) async {
        final modeFinder = find.text(modeTitle);
        // The mode tabs scroll too, and a tap on an off-screen tab misses.
        for (final dx in <double>[-120, 120]) {
          for (int step = 0;
              step < 12 && modeFinder.evaluate().isEmpty;
              step++) {
            await tester.drag(find.byType(ListView).first, Offset(dx, 0));
            await tester.pump(const Duration(milliseconds: 200));
          }
        }
        expect(modeFinder, findsOneWidget);
        await tester.ensureVisible(modeFinder);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(modeFinder);
        await tester.pump(const Duration(milliseconds: 1000));
      }

      // Helper function to reliably find and scroll to any preset chip horizontally
      Future<void> selectPreset(String name) async {
        final chipKey = ValueKey('preset_$name');
        final chipFinder = find.byKey(chipKey);

        // The list keeps its scroll position across modes, so the chip can be
        // on either side. Search forwards, then backwards.
        for (final dx in <double>[-120, 120]) {
          for (int step = 0;
              step < 8 && chipFinder.evaluate().isEmpty;
              step++) {
            await tester.drag(find.byType(ListView).last, Offset(dx, 0));
            await tester.pump(const Duration(milliseconds: 200));
          }
        }

        expect(chipFinder, findsOneWidget);
        // A chip can exist while still partly off screen, where a tap misses.
        await tester.ensureVisible(chipFinder);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(chipFinder);
        await tester.pump(const Duration(milliseconds: 1200));
      }

      // --- 1. PARTICLE SPHERE (Aurora) ---
      await selectMode('Particle Sphere');
      await selectPreset('Aurora');
      await takeScreenshot('01_particle_aurora');

      // --- 2. LIQUID METABALLS (Mercury) ---
      await selectMode('Liquid Blob');
      await selectPreset('Mercury');
      await takeScreenshot('02_liquid_mercury');

      // --- 3. SPIRAL GALAXY (Andromeda) ---
      await selectMode('Spiral Galaxy');
      await selectPreset('Andromeda');
      await takeScreenshot('04_galaxy_andromeda');

      // --- 4. HOLOGRAPHIC WIREFRAME (Hologram) ---
      await selectMode('Wireframe Holo');
      await selectPreset('Hologram');
      await takeScreenshot('06_wireframe_hologram');

      // --- 5. AUDIO SPECTRUM EQUALIZER (Neon) ---
      await selectMode('Audio Spectrum');
      await selectPreset('Neon Equalizer');
      await takeScreenshot('08_spectrum_neon');

      // --- 6. LIVE SHADER & AUDIO TUNING PANEL ---
      await selectMode('Wireframe Holo');
      await selectPreset('Hologram');
      final settingsBtn = find.byKey(const ValueKey('btn_settings'));
      expect(settingsBtn, findsOneWidget);
      await tester.tap(settingsBtn);
      await tester.pump(const Duration(milliseconds: 1200));
      await takeScreenshot('10_tuning_panel');

      // Close the sheet with its own button; it covers the settings button.
      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pump(const Duration(milliseconds: 600));

      // --- 7. 2.5D WAVE MESH (Oceanic Blue) ---
      await selectMode('Wave Mesh 2.5D');
      await selectPreset('Oceanic Blue');
      await takeScreenshot('11_wave_mesh_oceanic');

      // --- 8. 2D DYNAMIC CONSTELLATION (Neural Synapse) ---
      await selectMode('Constellation 2D');
      await selectPreset('Neural Synapse');
      await takeScreenshot('12_constellation_neural');

      // --- 9. APPLE SIRI CHROMATIC GLOW (Apple Classic) ---
      await selectMode('Siri Glow');
      await selectPreset('Apple Classic');
      await takeScreenshot('13_siri_glow_apple');

      // --- 10. QUANTUM FLARE 3D ORB (Quantum Blue) ---
      await selectMode('Quantum Flare');
      await selectPreset('Quantum Blue');
      await takeScreenshot('14_flare_quantum_blue');

      FlutterError.onError = originalOnError;
    });
  });
}
