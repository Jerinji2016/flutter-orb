<div align="center">

# 🔮 Flutter Orb (`flutter_orb`)

**High-performance, audio-reactive 3D particle voice orbs, Apple Siri chromatic glow, 2.5D wave meshes, dynamic constellations, liquid metaballs, wireframes & spectrum visualizers in Flutter**  
*Powered by Impeller-compatible GLSL runtime shaders & real-time microphone stream.*

<br />

[![Live Demo](https://img.shields.io/badge/Live%20Demo-flutter--orb.web.app-4285F4?style=flat-square&logo=googlechrome&logoColor=white)](https://flutter-orb.web.app/)
[![pub package](https://img.shields.io/pub/v/flutter_orb.svg?style=flat-square&color=0175C2&logo=dart&logoColor=white)](https://pub.dev/packages/flutter_orb)
[![CI Pipeline](https://img.shields.io/github/actions/workflow/status/Jerinji2016/flutter-orb/ci.yml?branch=main&label=CI&style=flat-square&logo=github)](https://github.com/Jerinji2016/flutter-orb/actions/workflows/ci.yml)
[![Deploy Demo](https://img.shields.io/github/actions/workflow/status/Jerinji2016/flutter-orb/deploy_web.yml?label=Firebase%20Hosting&style=flat-square&logo=firebase)](https://github.com/Jerinji2016/flutter-orb/actions/workflows/deploy_web.yml)
[![Codecov](https://img.shields.io/codecov/c/github/Jerinji2016/flutter-orb/main?style=flat-square&logo=codecov&logoColor=white)](https://codecov.io/gh/Jerinji2016/flutter-orb)
[![License: MIT](https://img.shields.io/badge/License-MIT-7952B3?style=flat-square)](LICENSE)

<br />

👉 **[Launch Interactive Web Demo →](https://flutter-orb.web.app/)** 👈

</div>

---

## 📸 Visual Showcase

<div align="center">

### ⚡ Siri Glow, Wave Mesh, Constellation & Particles
| Apple Siri Glow (`SiriOrb`) | 2.5D Wave Mesh (`WaveMeshOrb`) | 2D Constellation (`ConstellationOrb`) | Particle Sphere (`ParticleOrb`) |
| :---: | :---: | :---: | :---: |
| <img src="example/doc/screenshots/13_siri_glow_apple.png" width="180" alt="Apple Siri Glow" /> | <img src="example/doc/screenshots/11_wave_mesh_oceanic.png" width="180" alt="Wave Mesh Oceanic" /> | <img src="example/doc/screenshots/12_constellation_neural.png" width="180" alt="Constellation Neural" /> | <img src="example/doc/screenshots/01_particle_aurora.png" width="180" alt="Particle Sphere Aurora" /> |

### 🪐 Wireframe, Liquid, Spectrum & Tuning
| Holographic Wireframe (`WireframeOrb`) | Liquid Metaballs (`LiquidOrb`) | Audio Spectrum (`SpectrumOrb`) | Live Parameter Tuner |
| :---: | :---: | :---: | :---: |
| <img src="example/doc/screenshots/06_wireframe_hologram.png" width="180" alt="Wireframe Hologram" /> | <img src="example/doc/screenshots/02_liquid_mercury.png" width="180" alt="Liquid Mercury" /> | <img src="example/doc/screenshots/08_spectrum_neon.png" width="180" alt="Spectrum Neon" /> | <img src="example/doc/screenshots/10_tuning_panel.png" width="180" alt="Live Parameter Tuner" /> |

</div>

---

## ✨ Features

- ⚡ **7 Dedicated Visualizer Widgets**:
  - `SiriOrb`: Apple Siri / Apple Intelligence chromatic fluid glow with multi-pole rotating color vortices, spectral dispersion, and glowing core (`shaders/siri_orb.frag`).
  - `WaveMeshOrb`: 2.5D perspective undulating wave landscape with focal depth-of-field blur, distant bokeh circles, and glowing lattice nodes.
  - `ConstellationOrb`: 2D top-view dynamic particle constellation network with smooth quadratic distance-based line fadeout and audio surges.
  - `ParticleOrb`: Procedural 3D wave particle sphere with surface noise waves (`shaders/orb.frag`).
  - `LiquidOrb`: Raymarched Signed Distance Field (SDF) metaballs & gooey fluid blob with Blinn-Phong specular highlights and subsurface scattering (`shaders/liquid_orb.frag`).
  - `WireframeOrb`: Holographic rotating geodesic lattice with glowing vertex nodes and CRT scanlines (`shaders/wireframe_orb.frag`).
  - `SpectrumOrb`: Radial frequency equalizer bars and concentric oscillating waveform ribbons (`shaders/audio_spectrum.frag`).
- 🎙️ **Live Audio Reactive**: Streams microphone audio via `record` and splits it into bass, mid and treble, which drive size, movement and sparkle.
- 💬 **Assistant States**: `idle`, `listening`, `thinking` and `speaking`, with smooth transitions.
- 🌊 **Liquid-Smooth Dynamics**: Frame-rate independent smoothing with fast rise and slow fall, configurable noise floors, peak ceilings, and non-linear power curves.
- 🎨 **Type-Safe Specialized Styles & Presets**: Dedicated style models (`SiriOrbStyle`, `WaveMeshOrbStyle`, `ConstellationOrbStyle`, `ParticleOrbStyle`, `LiquidOrbStyle`, `WireframeOrbStyle`, `SpectrumOrbStyle`) with rich presets for each visualizer.
- 📱 **All-in-One & Standalone Modes**:
  - `AudioReactiveOrb`: Drop-in widget with automatic mic capture, lifecycle handling, permissions, and named constructors (`.siri()`, `.waveMesh()`, `.constellation()`, `.particle()`, `.liquid()`, `.wireframe()`, `.spectrum()`).
- 🧪 **Offline / Simulator Mode**: Built-in conversational speech, pulse, and sinusoidal wave simulation when microphone is unavailable.

---

## 🚀 Getting Started

### 1. Add Dependency

Add `flutter_orb` to your `pubspec.yaml`:

```yaml
dependencies:
  flutter_orb: ^1.2.0
```

### 2. Platform Permissions

#### Android (`android/app/src/main/AndroidManifest.xml`)
```xml
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

#### iOS (`ios/Runner/Info.plist`)
```xml
<key>NSMicrophoneUsageDescription</key>
<string>Microphone access is needed for the voice orb visualizer.</string>
```

#### macOS (`macos/Runner/Info.plist` & Entitlements)
In `Info.plist`:
```xml
<key>NSMicrophoneUsageDescription</key>
<string>Microphone access is needed for the voice orb visualizer.</string>
```
In `macos/Runner/DebugProfile.entitlements` and `Release.entitlements`:
```xml
<key>com.apple.security.device.audio-input</key>
<true/>
```

---

## 🛠️ Usage Examples

### 1. Drop-In Audio Reactive Orbs

Drop-in microphone visualizers with automatic capture, smoothing, and permission handling:

```dart
// 1. Apple Siri Chromatic Fluid Glow
AudioReactiveOrb.siri(
  style: SiriOrbStyle.appleClassic(),
  width: 300,
  height: 300,
)

// 2. 2.5D Perspective Wave Mesh with Focal Bokeh Blur
AudioReactiveOrb.waveMesh(
  style: WaveMeshOrbStyle.oceanicBlue(),
  width: 350,
  height: 350,
)

// 3. 2D Dynamic Proximity Constellation Network
AudioReactiveOrb.constellation(
  style: ConstellationOrbStyle.neuralSynapse(),
  width: 300,
  height: 300,
)

// 4. Particle Sphere
AudioReactiveOrb.particle(
  style: ParticleOrbStyle.aurora(),
  width: 300,
  height: 300,
)

// 5. Raymarched Liquid Metaballs
AudioReactiveOrb.liquid(
  style: LiquidOrbStyle.mercury(),
  width: 300,
  height: 300,
)

// 6. Holographic Geodesic Wireframe
AudioReactiveOrb.wireframe(
  style: WireframeOrbStyle.hologram(),
  width: 300,
  height: 300,
)

// 7. Radial Audio Spectrum Equalizer
AudioReactiveOrb.spectrum(
  style: SpectrumOrbStyle.neonEqualizer(),
  width: 300,
  height: 300,
)
```

---

### 2. Standalone Visualizer Widgets

Feed custom audio energy `[0.0 - 1.0]` (from a player, TTS, speech synthesizer, or animation):

```dart
// Apple Siri Glow
SiriOrb(
  audioEnergy: 0.65,
  style: SiriOrbStyle.appleClassic(),
  width: 280,
  height: 280,
)

// 2.5D Wave Mesh Orb
WaveMeshOrb(
  audioEnergy: 0.65,
  style: WaveMeshOrbStyle.oceanicBlue(),
  width: 320,
  height: 320,
)

// Constellation Orb
ConstellationOrb(
  energyListenable: myEnergyNotifier,
  style: ConstellationOrbStyle.deepSpace(),
)

// Liquid Orb
LiquidOrb(
  audioEnergy: 0.75,
  style: LiquidOrbStyle.lava(),
  width: 250,
  height: 250,
)

// Wireframe Orb
WireframeOrb(
  energyListenable: myVoiceController,
  style: WireframeOrbStyle.matrix(),
)

// Spectrum Orb
SpectrumOrb(
  energyListenable: myVoiceController,
  style: SpectrumOrbStyle.sunsetEcho(),
)
```

---

### 3. Custom Controller & Audio Tuning

Customize sensitivity, decibel floors, smoothing responsiveness, or switch between live mic and simulation:

```dart
final controller = VoiceOrbController(
  minDb: -55.0, // Noise floor threshold
  maxDb: -5.0,  // Peak loudness threshold
  smoothingFactor: 0.35, // How fast the orb rises
  releaseFactor: 0.14, // How fast it falls
  powerBoost: 1.5, // Non-linear response curve
);

// Start live microphone capture
await controller.start();

// Or enable simulated speech cadence for emulators or testing
controller.setSimulated(true, mode: SimulationMode.speech);
```

#### Assistant states

```dart
controller.state = OrbState.thinking; // idle, listening (default), thinking, speaking

// While speaking, feed your text-to-speech level, or leave it to be simulated.
controller.state = OrbState.speaking;
controller.setManualEnergy(level); // or setManualBands(AudioBands(bass: ..., mid: ..., treble: ...))
```

If you drive the controller yourself, call `controller.tick(dt)` once per frame with the real number of seconds elapsed.

---

### 4. Specialized Style Presets

Each widget has its own strongly-typed configuration model with tailored presets:

#### Siri Glow Presets (`SiriOrbStyle`)
- `SiriOrbStyle.appleClassic()` — Iconic Apple Intelligence / Siri chromatic fluid glow (Cyan, Magenta, Amber, Indigo)
- `SiriOrbStyle.cosmicAurora()` — Boreal emerald and jade with electric blue and deep violet vortices
- `SiriOrbStyle.electricPrism()` — Hyper-vibrant rainbow chromatic dispersion and neon laser flares
- `SiriOrbStyle.sunsetGlow()` — Warm velvet wine with radiating sunset orange, rose magenta, and solar gold

#### Wave Mesh Presets (`WaveMeshOrbStyle`)
- `WaveMeshOrbStyle.oceanicBlue()` — Deep midnight sea with radiant sky azure waves and glowing bokeh orbs
- `WaveMeshOrbStyle.cyberGrid()` — Synthwave twilight with electric magenta ridges and neon teal bokeh
- `WaveMeshOrbStyle.auroraGreen()` — Deep boreal emerald with luminous mint ripples and jade horizon nodes
- `WaveMeshOrbStyle.solarGold()` — Warm obsidian amber with radiant 24k gold wave surges and sunlit bokeh

#### Constellation Presets (`ConstellationOrbStyle`)
- `ConstellationOrbStyle.deepSpace()` — Midnight navy backdrop with celestial cyan nodes and star charts
- `ConstellationOrbStyle.neuralSynapse()` — Deep purple cortex with electric magenta synaptic spikes
- `ConstellationOrbStyle.matrixNodes()` — Terminal slate black with glowing emerald data packets
- `ConstellationOrbStyle.quantumAmber()` — Warm bronze obsidian with radiant gold energy linkages

#### Particle Presets (`ParticleOrbStyle` / `OrbStyle`)
- `ParticleOrbStyle.aurora()` — Cyan & Electric Blue
- `ParticleOrbStyle.cyberpunk()` — Neon Magenta & Electric Teal
- `ParticleOrbStyle.solar()` — Solar Flare Crimson & Radiant Gold
- `ParticleOrbStyle.emerald()` — Emerald Deep Teal & Mint
- `ParticleOrbStyle.neonRose()` — Royal Purple & Hot Pink
- `ParticleOrbStyle.monochrome()` — Slate & Radiant White

#### Liquid Presets (`LiquidOrbStyle`)
- `LiquidOrbStyle.mercury()` — Molten chrome/silver with electric blue rim glow
- `LiquidOrbStyle.lava()` — Obsidian core with glowing magma orange crests
- `LiquidOrbStyle.plasma()` — Deep violet to hot neon pink fluid
- `LiquidOrbStyle.toxicSlime()` — Radioactive dark emerald & vibrant lime
- `LiquidOrbStyle.amethyst()` — Deep indigo & radiant purple

#### Wireframe Presets (`WireframeOrbStyle`)
- `WireframeOrbStyle.hologram()` — Sci-fi cyan & pure white holographic HUD
- `WireframeOrbStyle.matrix()` — Terminal black with luminous green matrix nodes
- `WireframeOrbStyle.cyberLattice()` — Synthwave magenta with cyan vertices
- `WireframeOrbStyle.goldenCortex()` — Warm amber neural lattice in 24k gold
- `WireframeOrbStyle.stealthRed()` — Carbon charcoal with sharp laser crimson

#### Spectrum Presets (`SpectrumOrbStyle`)
- `SpectrumOrbStyle.neonEqualizer()` — Deep blue to electric cyan equalizer bars
- `SpectrumOrbStyle.sunsetEcho()` — Royal purple to radiant sunset amber ribbons
- `SpectrumOrbStyle.vaporwave()` — Retro pastel violet & mint turquoise
- `SpectrumOrbStyle.radiantGreen()` — Emerald core with lime frequency bars
- `SpectrumOrbStyle.monochrome()` — Minimal dark slate & pure white illuminated caps

---

## 📄 License

MIT License. See [LICENSE](LICENSE) for details.
