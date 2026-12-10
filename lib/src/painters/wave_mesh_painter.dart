import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/rendering.dart';
import '../models/audio_bands.dart';
import '../models/wave_mesh_orb_style.dart';

/// High-performance 2.5D Perspective Undulating Wave Mesh Painter.
///
/// Renders a dynamic 3D undulating network grid with depth-of-field focal blur,
/// soft circular bokeh discs on distant crests, and crisp foreground lattice nodes.
class WaveMeshPainter extends CustomPainter {
  final double time;
  final double audioEnergy;

  /// Audio energy by frequency. Flat at [audioEnergy] when not given.
  final AudioBands? bands;
  final WaveMeshOrbStyle style;

  /// How far in front of the first grid row the mesh extends, as a fraction of
  /// the grid's depth.
  static const double _frontDepth = 0.18;

  /// Opacity of row [r]: rows in front of the first fade down to 30%, so that
  /// they don't compete with whatever is drawn over them.
  static double _frontFade(int r, int frontRows) => r >= 0 ? 1.0 : 1.0 + 0.7 * r / frontRows;

  // Reusable Float32 coordinate cache for grid points: [screenX, screenY, depth, waveHeight]
  Float32List? _pointCache;
  int _pointCacheCapacity = 0;

  WaveMeshPainter({
    required this.time,
    required this.audioEnergy,
    this.bands,
    required this.style,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rows = style.gridRows;
    final cols = style.gridColumns;

    // Extra rows nearer to the camera than v = 0, so that the front of the
    // wave starts below the viewport instead of ending in mid air.
    final frontRows = (_frontDepth * (rows - 1)).ceil();
    final totalPoints = (frontRows + rows) * cols;
    final requiredFloats = totalPoints * 4;

    if (_pointCache == null || _pointCacheCapacity < requiredFloats) {
      _pointCache = Float32List(requiredFloats);
      _pointCacheCapacity = requiredFloats;
    }

    final double audio = audioEnergy.clamp(0.0, 1.0);
    final double t = time * style.speedMultiplier;
    final b = bands ?? AudioBands.flat(audio);
    final double cx = size.width * 0.5;
    final double cy = size.height * 0.54;
    final double baseDimension = min(size.width, size.height);

    // --- 1. Background Atmosphere / Deep Glow Backdrop ---
    final bgGlowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          style.activeColor.withValues(alpha: 0.22 + audio * 0.18),
          style.silentColor.withValues(alpha: 0.12),
          const Color(0x00000000),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(
        center: Offset(cx, cy * 0.85),
        radius: baseDimension * (style.baseRadius * 3.0),
      ));
    canvas.drawCircle(
      Offset(cx, cy * 0.85),
      baseDimension * (style.baseRadius * 3.0),
      bgGlowPaint,
    );

    // --- 2. Calculate 3D Wave Displacements and Perspective Projections ---
    final double freq = style.waveFrequency;
    final double amp = style.waveAmplitude * (size.height * 0.24) * (1.0 + b.mid * 2.2 * style.glowIntensity);
    final double pitch = style.perspectivePitch;
    final double cosPitch = cos(pitch);
    final double sinPitch = sin(pitch);

    final double gridSpanX = size.width * 0.66;
    const double gridSpanZ = 2.8;

    // Perspective scale of the row at v = 0.
    final double nearPerspective = 1.85 / max(0.2, 1.0 - 0.45 * cosPitch * 0.45);

    for (int r = -frontRows; r < rows; r++) {
      final double v = r / (rows - 1); // below 0.0 in front, 1.0 far
      final double zDepth = 1.0 + v * gridSpanZ;

      for (int c = 0; c < cols; c++) {
        final double u = ((c / (cols - 1)) - 0.5) * 2.0; // -1.0 left -> 1.0 right
        final int index = ((r + frontRows) * cols + c) * 4;

        // Compound undulating wave harmonics
        final double w1 = sin(u * 2.6 * freq + t * 1.5) * cos(v * 2.2 * freq - t * 1.1);
        final double w2 = sin((u * 1.8 + v * 2.4) * freq - t * 1.7) * 0.55;
        final double w3 = cos(u * 4.2 * freq - t * 2.1) * sin(v * 3.6 * freq + t * 1.3) * 0.32;

        // Lateral mountain ridge crests at the flanks (matching reference aesthetic)
        final double flankElevation = (u * u) * 0.45 * sin(v * 3.2 * freq + t * 0.9);
        final double waveVal = (w1 + w2 + w3 + flankElevation);
        final double yWave = -waveVal * amp;

        // 3D Perspective Rotation
        final double x3d = u * gridSpanX * (1.0 + v * 0.45);
        final double zRot = zDepth + (v - 0.45) * cosPitch * 0.45;
        final double perspective = 1.85 / max(0.2, zRot);

        // Stop the front rows' crests from growing with perspective, or they
        // would swing back up into view.
        final double damping = v < 0 ? min(1.0, nearPerspective / perspective) : 1.0;
        final double yRot = yWave * damping * cosPitch - (v - 0.45) * (size.height * 0.52) * sinPitch;
        final double sx = cx + x3d * perspective;
        final double sy = cy + yRot * perspective;

        _pointCache![index] = sx;
        _pointCache![index + 1] = sy;
        _pointCache![index + 2] = v; // Normalized depth
        _pointCache![index + 3] = waveVal; // Wave height normalized
      }
    }

    // --- 3. Render Background Focal Bokeh Discs (Depth of Field) ---
    if (style.showBokehCircles && style.depthOfField > 0.05) {
      final bokehColor = Color.lerp(
        style.silentColor,
        style.activeColor,
        0.55 + audio * 0.45,
      )!;

      final bokehPaint = Paint()
        ..shader = RadialGradient(
          colors: [bokehColor, bokehColor.withValues(alpha: 0.3), bokehColor.withValues(alpha: 0.0)],
          stops: const [0.0, 0.6, 1.0],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1.0));

      for (int r = rows - 1; r >= 0; r--) {
        final double v = r / (rows - 1);
        if (v < style.focalDistance) continue; // Only far-field bokeh

        final double focalDelta = (v - style.focalDistance) / (1.0 - style.focalDistance);
        if (focalDelta <= 0.1) continue;

        for (int c = 0; c < cols; c += 2) {
          final int index = ((r + frontRows) * cols + c) * 4;
          final double sx = _pointCache![index];
          final double sy = _pointCache![index + 1];
          final double waveVal = _pointCache![index + 3];

          // Render bokeh discs on wave crests and elevated terrain
          if (waveVal > 0.12 || (v > 0.7 && c % 3 == 0)) {
            final double bokehRadius = focalDelta * (16.0 * style.depthOfField) * (1.0 + waveVal * 0.4 + b.bass * 0.3);

            final double alpha = (focalDelta * 0.35 + waveVal * 0.25).clamp(0.04, 0.48) * style.glowIntensity;

            // The paint's alpha scales the whole gradient.
            bokehPaint.color = const Color(0xFFFFFFFF).withValues(alpha: alpha.clamp(0.0, 1.0));
            canvas.save();
            canvas.translate(sx, sy);
            canvas.scale(bokehRadius);
            canvas.drawCircle(Offset.zero, 1.0, bokehPaint);
            canvas.restore();
          }
        }
      }
    }

    // --- 4. Render Interconnecting Mesh Lattice Lines ---
    final Color baseLineColor = Color.lerp(
      style.silentColor,
      style.activeColor,
      0.65 + audio * 0.35,
    )!;

    final linePaint = Paint()
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    // Each row's segments as [x1, y1, x2, y2, ...] for drawRawPoints.
    final gridLines = Float32List((cols - 1) * 4 + cols * 4);
    final diagonals = Float32List((cols - 1) * 4);

    for (int r = -frontRows; r < rows; r++) {
      final double v = r / (rows - 1);
      final double depthFade = (1.0 - v * 0.55).clamp(0.2, 1.0);
      final double alpha =
          (style.lineOpacity * depthFade * (0.75 + audio * 0.35)).clamp(0.05, 1.0) * _frontFade(r, frontRows);
      linePaint.strokeWidth = max(
        0.5,
        style.lineThickness * (1.3 - max(0.0, v) * 0.7) * (1.0 + audio * 0.2),
      );

      int g = 0;
      int d = 0;
      void segment(Float32List buffer, int at, int from, int to) {
        buffer[at] = _pointCache![from];
        buffer[at + 1] = _pointCache![from + 1];
        buffer[at + 2] = _pointCache![to];
        buffer[at + 3] = _pointCache![to + 1];
      }

      for (int c = 0; c < cols; c++) {
        final int idx = ((r + frontRows) * cols + c) * 4;
        // Horizontal connecting line (c -> c + 1)
        if (c < cols - 1) {
          segment(gridLines, g, idx, idx + 4);
          g += 4;
        }
        if (r < rows - 1) {
          // Depth connecting line (r -> r + 1)
          segment(gridLines, g, idx, idx + cols * 4);
          g += 4;
          // Diagonal cross line for triangular lattice mesh
          if (c < cols - 1) {
            segment(diagonals, d, idx, idx + (cols + 1) * 4);
            d += 4;
          }
        }
      }

      linePaint.color = baseLineColor.withValues(alpha: alpha);
      canvas.drawRawPoints(PointMode.lines, Float32List.sublistView(gridLines, 0, g), linePaint);
      linePaint.color = baseLineColor.withValues(alpha: alpha * 0.55);
      canvas.drawRawPoints(PointMode.lines, Float32List.sublistView(diagonals, 0, d), linePaint);
    }

    // --- 5. Render Crisp Foreground / Midground Node Junctions & Peak Sparkles ---
    final Color nodeColor = Color.lerp(
      style.silentColor,
      style.activeColor,
      0.85 + audio * 0.15,
    )!;

    final nodePaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;

    final sparklePaint = Paint()..isAntiAlias = true;
    final double sparkleAlpha = (0.75 + audio * 0.25).clamp(0.0, 1.0);

    for (int r = -frontRows; r < rows; r++) {
      final double v = r / (rows - 1);
      final double depthScale = (1.25 - v * 0.75).clamp(0.35, 1.25);
      final double nodeAlpha = ((1.0 - v * 0.45) * (0.8 + audio * 0.2)).clamp(0.2, 1.0) * _frontFade(r, frontRows);

      nodePaint.color = nodeColor.withValues(alpha: nodeAlpha);

      for (int c = 0; c < cols; c++) {
        final int idx = ((r + frontRows) * cols + c) * 4;
        final double sx = _pointCache![idx];
        final double sy = _pointCache![idx + 1];
        final double waveVal = _pointCache![idx + 3];

        final double radius = max(
          0.8,
          style.nodeGlowSize * depthScale * (1.0 + waveVal * 0.3 + audio * 0.25),
        );

        canvas.drawCircle(Offset(sx, sy), radius, nodePaint);

        // Bright white-hot sparkle highlights on wave peaks
        if (waveVal > 0.45 || (b.treble > 0.4 && waveVal > 0.25)) {
          sparklePaint.color = const Color(0xFFFFFFFF).withValues(alpha: sparkleAlpha * _frontFade(r, frontRows));
          canvas.drawCircle(
            Offset(sx, sy),
            max(0.6, radius * 0.6),
            sparklePaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant WaveMeshPainter oldDelegate) {
    return oldDelegate.time != time ||
        oldDelegate.audioEnergy != audioEnergy ||
        oldDelegate.bands != bands ||
        oldDelegate.style != style;
  }
}
