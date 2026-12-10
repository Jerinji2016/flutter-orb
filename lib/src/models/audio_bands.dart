import 'dart:math';

import 'package:flutter/foundation.dart';

/// Audio energy split by frequency, each value in the range [0.0, 1.0].
@immutable
class AudioBands {
  /// Number of values in [spectrum].
  static const int spectrumLength = 16;

  /// Low frequencies. Visualizers use this for size.
  final double bass;

  /// Middle frequencies. Visualizers use this for deformation.
  final double mid;

  /// High frequencies. Visualizers use this for glow and sparkle.
  final double treble;

  /// [spectrumLength] bands from low to high, or null when only the overall
  /// loudness is known.
  final List<double>? spectrum;

  const AudioBands({
    required this.bass,
    required this.mid,
    required this.treble,
    this.spectrum,
  });

  /// Bands for a source with no frequency information.
  const AudioBands.flat(double energy)
      : bass = energy,
        mid = energy,
        treble = energy,
        spectrum = null;

  /// Derives [bass], [mid] and [treble] from a [spectrum].
  factory AudioBands.fromSpectrum(List<double> spectrum) {
    assert(spectrum.length == spectrumLength);
    double peak(int from, int to) => spectrum.sublist(from, to).reduce(max);
    return AudioBands(
      bass: peak(0, 5),
      mid: peak(5, 11),
      treble: peak(11, spectrumLength),
      spectrum: List.unmodifiable(spectrum),
    );
  }

  /// The bands a visualizer should draw: those of [source] when it provides
  /// them, otherwise flat bands at [energy]. An explicit [override] energy
  /// takes precedence over the source.
  static AudioBands resolve(double? override, Object? source, double energy) {
    if (override != null) return AudioBands.flat(override);
    if (source is AudioBandsSource) return source.bands;
    return AudioBands.flat(energy);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AudioBands &&
          other.bass == bass &&
          other.mid == mid &&
          other.treble == treble &&
          listEquals(other.spectrum, spectrum);

  @override
  int get hashCode => Object.hash(bass, mid, treble, spectrum == null ? null : Object.hashAll(spectrum!));
}

/// Something that can report audio energy by frequency, such as
/// `VoiceOrbController`.
abstract class AudioBandsSource {
  AudioBands get bands;
}
