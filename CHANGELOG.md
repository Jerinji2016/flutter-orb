## 1.2.0 (2026-12-10)

- Feature: Added more visualizations (#8)

- **Breaking:** the default blue/cyan preset is now `OrbStyle.aurora()`.
- Fix: disposing a `VoiceOrbController` while `start()` or `stop()` is pending no longer throws.
- **Breaking:** removed the Quantum Flare (`FlareOrb`) and Spiral Galaxy (`GalaxyOrb`) visualizers.
- Fix: `SiriOrb` rendered blank on Android with Impeller (OpenGL ES).
- `WaveMeshOrb`: the front of the wave now runs past the bottom edge of the widget, fades as it comes forward, and paints with fewer draw calls.
- Feature: visualizers react to bass, mid and treble separately. `SpectrumOrb` bars show real frequencies.
- Feature: assistant states via `VoiceOrbController.state` (`idle`, `listening`, `thinking`, `speaking`).
- **Breaking:** smoothing is now based on elapsed time, with a slower fall than rise. `smoothingFactor` now defaults to 0.35 and means the share covered in 1/60 s; see `releaseFactor`.
- **Breaking:** the microphone is read as a 16 kHz PCM stream. `pollingInterval` no longer does anything.
- The package no longer imports Material, which newer Flutter versions deprecate. The loading spinner now takes the style's active color.
- `ParticleOrb` breathes gently in silence (`breathingAmplitude`, 0 to turn off).
- `SiriOrb`: smaller centre, so the ribbons stay visible at loud levels.

## 1.1.0 (2026-09-29)

- Feature: idle turbulence (#7)

## 1.0.1 (2026-09-28)

- ci: configure tag publish trigger on v* and enable RELEASE_TOKEN tag pushing

## 1.0.0

- Initial release of `flutter_orb`.
- GPU-accelerated raymarched Simplex noise particle orb using Flutter's native `FragmentProgram` API.
- Audio-reactive microphone streaming with `record` package.
- Exponential Moving Average (EMA) audio smoothing, configurable noise floors, and decibel normalization.
- Preset visual styles: a default blue/cyan preset, `cyberpunk()`, `solar()`, `emerald()`, `neonRose()`, `monochrome()`.
- Built-in simulation modes (`speech`, `pulse`, `sine`, `idle`) for emulators and previewing without microphone access.
- Drop-in `AudioReactiveOrb` and pure `ParticleOrb` widgets.
