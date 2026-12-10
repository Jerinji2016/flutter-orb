import 'dart:ui';
import 'package:flutter/rendering.dart';
import '../models/audio_bands.dart';
import '../models/liquid_orb_style.dart';

/// CustomPainter that binds shader uniforms and paints the raymarched liquid metaball orb.
class LiquidOrbPainter extends CustomPainter {
  final FragmentShader shader;
  final double time;
  final double audioEnergy;

  /// Audio energy by frequency. Flat at [audioEnergy] when not given.
  final AudioBands? bands;
  final LiquidOrbStyle style;

  LiquidOrbPainter({
    required this.shader,
    required this.time,
    required this.audioEnergy,
    this.bands,
    required this.style,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final double audio = audioEnergy.clamp(0.0, 1.0);
    final b = bands ?? AudioBands.flat(audio);

    // 0, 1: uResolution (vec2)
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);

    // 2: uTime (float)
    shader.setFloat(2, time);

    // 3: uAudio (float)
    shader.setFloat(3, b.mid.clamp(0.0, 1.0));

    // 4, 5, 6: uSilentColor (vec3 normalized RGB)
    shader.setFloat(4, style.silentColor.r);
    shader.setFloat(5, style.silentColor.g);
    shader.setFloat(6, style.silentColor.b);

    // 7, 8, 9: uActiveColor (vec3 normalized RGB)
    shader.setFloat(7, style.activeColor.r);
    shader.setFloat(8, style.activeColor.g);
    shader.setFloat(9, style.activeColor.b);

    // 10: uBaseRadius (float)
    shader.setFloat(10, style.baseRadius * (1.0 + 0.12 * (b.bass - audio)));

    // 11: uGlowIntensity (float)
    shader.setFloat(11, style.glowIntensity * (1.0 + 0.6 * (b.treble - audio)).clamp(0.0, 2.0));

    // 12: uSpeedMultiplier (float)
    shader.setFloat(12, style.speedMultiplier);

    // 13: uViscosity (float)
    shader.setFloat(13, style.viscosity);

    // 14: uBlobScale (float)
    shader.setFloat(14, style.blobScale);

    // 15: uSpecularShininess (float)
    shader.setFloat(15, style.specularShininess);

    // 16: uRefractiveGlow (float)
    shader.setFloat(16, style.refractiveGlow);

    final paint = Paint()..shader = shader;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant LiquidOrbPainter oldDelegate) {
    return oldDelegate.time != time ||
        oldDelegate.audioEnergy != audioEnergy ||
        oldDelegate.bands != bands ||
        oldDelegate.style != style ||
        oldDelegate.shader != shader;
  }
}
