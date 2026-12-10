import 'package:flutter/painting.dart';
import 'package:flutter_orb/flutter_orb.dart';
import 'package:flutter_test/flutter_test.dart';

/// A copy with nothing changed must be equal, and changing any one field must not.
void checkStyle<T extends Object>(T style, T copy, Map<String, T> changed, List<T> presets) {
  expect(copy, style);
  expect(copy.hashCode, style.hashCode);
  changed.forEach((field, other) {
    expect(other, isNot(style), reason: field);
  });
  expect(presets.toSet(), hasLength(presets.length));
}

void main() {
  test('ParticleOrbStyle equality, copyWith and presets', () {
    const style = ParticleOrbStyle();
    checkStyle<ParticleOrbStyle>(style, style.copyWith(), {
      'silentColor': style.copyWith(silentColor: const Color(0xFF123456)),
      'activeColor': style.copyWith(activeColor: const Color(0xFF123456)),
      'baseRadius': style.copyWith(baseRadius: 0.123),
      'glowIntensity': style.copyWith(glowIntensity: 0.123),
      'speedMultiplier': style.copyWith(speedMultiplier: 0.123),
      'idleTurbulence': style.copyWith(idleTurbulence: 0.123),
      'particleCount': style.copyWith(particleCount: 7),
      'particleSize': style.copyWith(particleSize: 0.123),
      'waveFrequency': style.copyWith(waveFrequency: 0.123),
      'waveAmplitude': style.copyWith(waveAmplitude: 0.123),
      'breathingAmplitude': style.copyWith(breathingAmplitude: 0.123),
    }, [
      ParticleOrbStyle.aurora(),
      ParticleOrbStyle.cyberpunk(),
      ParticleOrbStyle.solar(),
      ParticleOrbStyle.emerald(),
      ParticleOrbStyle.neonRose(),
      ParticleOrbStyle.monochrome(),
    ]);
  });

  test('LiquidOrbStyle equality, copyWith and presets', () {
    const style = LiquidOrbStyle();
    checkStyle<LiquidOrbStyle>(style, style.copyWith(), {
      'silentColor': style.copyWith(silentColor: const Color(0xFF123456)),
      'activeColor': style.copyWith(activeColor: const Color(0xFF123456)),
      'baseRadius': style.copyWith(baseRadius: 0.123),
      'glowIntensity': style.copyWith(glowIntensity: 0.123),
      'speedMultiplier': style.copyWith(speedMultiplier: 0.123),
      'viscosity': style.copyWith(viscosity: 0.123),
      'blobScale': style.copyWith(blobScale: 0.123),
      'specularShininess': style.copyWith(specularShininess: 0.123),
      'refractiveGlow': style.copyWith(refractiveGlow: 0.123),
      'wobbleFrequency': style.copyWith(wobbleFrequency: 0.123),
    }, [
      LiquidOrbStyle.mercury(),
      LiquidOrbStyle.lava(),
      LiquidOrbStyle.plasma(),
      LiquidOrbStyle.toxicSlime(),
      LiquidOrbStyle.amethyst(),
    ]);
  });

  test('WireframeOrbStyle equality, copyWith and presets', () {
    const style = WireframeOrbStyle();
    checkStyle<WireframeOrbStyle>(style, style.copyWith(), {
      'silentColor': style.copyWith(silentColor: const Color(0xFF123456)),
      'activeColor': style.copyWith(activeColor: const Color(0xFF123456)),
      'baseRadius': style.copyWith(baseRadius: 0.123),
      'glowIntensity': style.copyWith(glowIntensity: 0.123),
      'speedMultiplier': style.copyWith(speedMultiplier: 0.123),
      'gridDensity': style.copyWith(gridDensity: 0.123),
      'lineThickness': style.copyWith(lineThickness: 0.123),
      'vertexGlowSize': style.copyWith(vertexGlowSize: 0.123),
      'scanlineIntensity': style.copyWith(scanlineIntensity: 0.123),
      'glitchIntensity': style.copyWith(glitchIntensity: 0.123),
    }, [
      WireframeOrbStyle.hologram(),
      WireframeOrbStyle.matrix(),
      WireframeOrbStyle.cyberLattice(),
      WireframeOrbStyle.goldenCortex(),
      WireframeOrbStyle.stealthRed(),
    ]);
  });

  test('SpectrumOrbStyle equality, copyWith and presets', () {
    const style = SpectrumOrbStyle();
    checkStyle<SpectrumOrbStyle>(style, style.copyWith(), {
      'silentColor': style.copyWith(silentColor: const Color(0xFF123456)),
      'activeColor': style.copyWith(activeColor: const Color(0xFF123456)),
      'baseRadius': style.copyWith(baseRadius: 0.123),
      'glowIntensity': style.copyWith(glowIntensity: 0.123),
      'speedMultiplier': style.copyWith(speedMultiplier: 0.123),
      'barCount': style.copyWith(barCount: 7),
      'barHeightScale': style.copyWith(barHeightScale: 0.123),
      'barWidth': style.copyWith(barWidth: 0.123),
      'ribbonThickness': style.copyWith(ribbonThickness: 0.123),
      'peakDecayRate': style.copyWith(peakDecayRate: 0.123),
    }, [
      SpectrumOrbStyle.neonEqualizer(),
      SpectrumOrbStyle.sunsetEcho(),
      SpectrumOrbStyle.vaporwave(),
      SpectrumOrbStyle.radiantGreen(),
      SpectrumOrbStyle.monochrome(),
    ]);
  });

  test('SiriOrbStyle equality, copyWith and presets', () {
    const style = SiriOrbStyle();
    checkStyle<SiriOrbStyle>(style, style.copyWith(), {
      'silentColor': style.copyWith(silentColor: const Color(0xFF123456)),
      'activeColor': style.copyWith(activeColor: const Color(0xFF123456)),
      'tertiaryColor': style.copyWith(tertiaryColor: const Color(0xFF123456)),
      'quaternaryColor': style.copyWith(quaternaryColor: const Color(0xFF123456)),
      'baseRadius': style.copyWith(baseRadius: 0.123),
      'glowIntensity': style.copyWith(glowIntensity: 0.123),
      'speedMultiplier': style.copyWith(speedMultiplier: 0.123),
      'chromaticIntensity': style.copyWith(chromaticIntensity: 0.123),
      'fluidSwirlSpeed': style.copyWith(fluidSwirlSpeed: 0.123),
      'edgeBlur': style.copyWith(edgeBlur: 0.123),
      'waveDeformation': style.copyWith(waveDeformation: 0.123),
    }, [
      SiriOrbStyle.appleClassic(),
      SiriOrbStyle.cosmicAurora(),
      SiriOrbStyle.electricPrism(),
      SiriOrbStyle.sunsetGlow(),
    ]);
  });

  test('WaveMeshOrbStyle equality, copyWith and presets', () {
    const style = WaveMeshOrbStyle();
    checkStyle<WaveMeshOrbStyle>(style, style.copyWith(), {
      'silentColor': style.copyWith(silentColor: const Color(0xFF123456)),
      'activeColor': style.copyWith(activeColor: const Color(0xFF123456)),
      'baseRadius': style.copyWith(baseRadius: 0.123),
      'glowIntensity': style.copyWith(glowIntensity: 0.123),
      'speedMultiplier': style.copyWith(speedMultiplier: 0.123),
      'gridRows': style.copyWith(gridRows: 7),
      'gridColumns': style.copyWith(gridColumns: 7),
      'waveAmplitude': style.copyWith(waveAmplitude: 0.123),
      'waveFrequency': style.copyWith(waveFrequency: 0.123),
      'perspectivePitch': style.copyWith(perspectivePitch: 0.123),
      'depthOfField': style.copyWith(depthOfField: 0.123),
      'focalDistance': style.copyWith(focalDistance: 0.123),
      'nodeGlowSize': style.copyWith(nodeGlowSize: 0.123),
      'lineThickness': style.copyWith(lineThickness: 0.123),
      'lineOpacity': style.copyWith(lineOpacity: 0.123),
      'showBokehCircles': style.copyWith(showBokehCircles: !style.showBokehCircles),
    }, [
      WaveMeshOrbStyle.oceanicBlue(),
      WaveMeshOrbStyle.cyberGrid(),
      WaveMeshOrbStyle.auroraGreen(),
      WaveMeshOrbStyle.solarGold(),
    ]);
  });

  test('ConstellationOrbStyle equality, copyWith and presets', () {
    const style = ConstellationOrbStyle();
    checkStyle<ConstellationOrbStyle>(style, style.copyWith(), {
      'silentColor': style.copyWith(silentColor: const Color(0xFF123456)),
      'activeColor': style.copyWith(activeColor: const Color(0xFF123456)),
      'baseRadius': style.copyWith(baseRadius: 0.123),
      'glowIntensity': style.copyWith(glowIntensity: 0.123),
      'speedMultiplier': style.copyWith(speedMultiplier: 0.123),
      'particleCount': style.copyWith(particleCount: 7),
      'maxConnectionDistance': style.copyWith(maxConnectionDistance: 0.123),
      'particleSpeed': style.copyWith(particleSpeed: 0.123),
      'particleRadius': style.copyWith(particleRadius: 0.123),
      'lineThickness': style.copyWith(lineThickness: 0.123),
      'lineGlowIntensity': style.copyWith(lineGlowIntensity: 0.123),
      'audioImpulseForce': style.copyWith(audioImpulseForce: 0.123),
      'showBoundaryGlow': style.copyWith(showBoundaryGlow: !style.showBoundaryGlow),
      'interactionRadius': style.copyWith(interactionRadius: 0.123),
    }, [
      ConstellationOrbStyle.deepSpace(),
      ConstellationOrbStyle.neuralSynapse(),
      ConstellationOrbStyle.matrixNodes(),
      ConstellationOrbStyle.quantumAmber(),
    ]);
  });

  test('AudioBands compares by value', () {
    final spectrum = List.generate(AudioBands.spectrumLength, (i) => i / 16);
    final bands = AudioBands.fromSpectrum(spectrum);
    expect(bands, AudioBands.fromSpectrum([...spectrum]));
    expect(bands.hashCode, AudioBands.fromSpectrum([...spectrum]).hashCode);
    expect(bands, isNot(const AudioBands.flat(0.5)));
    expect(const AudioBands.flat(0.5).hashCode, const AudioBands.flat(0.5).hashCode);
    expect(AudioBands.resolve(0.3, null, 0.9), const AudioBands.flat(0.3));
    expect(AudioBands.resolve(null, null, 0.9), const AudioBands.flat(0.9));
  });
}
