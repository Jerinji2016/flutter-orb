import 'dart:math';
import 'dart:typed_data';

/// Loudness and spectrum of a stretch of audio.
class AudioFrame {
  /// Peak level in dBFS.
  final double peakDb;

  /// Level of each frequency band in dBFS, from low to high. Null until a full
  /// analysis window has been received.
  final List<double>? bandsDb;

  const AudioFrame(this.peakDb, this.bandsDb);
}

/// Turns a stream of mono 16-bit little-endian PCM into [AudioFrame]s.
class AudioAnalyzer {
  static const double silenceDb = -160.0;

  final int sampleRate;
  final int bandCount;
  final int windowSize;

  final Float64List _window;
  int _filled = 0;
  int? _pendingByte;
  List<double>? _bandsDb;

  AudioAnalyzer({this.sampleRate = 16000, this.bandCount = 16, this.windowSize = 512})
      : assert(windowSize & (windowSize - 1) == 0, 'windowSize must be a power of two'),
        _window = Float64List(windowSize);

  /// Adds a chunk of any length and returns the level of what it contained.
  AudioFrame add(Uint8List bytes) {
    var peak = 0.0;
    var i = 0;
    while (i < bytes.length) {
      final int low;
      if (_pendingByte != null) {
        low = _pendingByte!;
        _pendingByte = null;
      } else {
        low = bytes[i++];
        if (i >= bytes.length) {
          _pendingByte = low;
          break;
        }
      }
      var value = low | (bytes[i++] << 8);
      if (value >= 0x8000) value -= 0x10000;

      final sample = value / 32768.0;
      peak = max(peak, sample.abs());
      _window[_filled++] = sample;
      if (_filled == windowSize) {
        _bandsDb = _analyze();
        _filled = 0;
      }
    }
    return AudioFrame(_toDb(peak), _bandsDb);
  }

  static double _toDb(double amplitude) => amplitude <= 0 ? silenceDb : max(silenceDb, 20 * log(amplitude) / ln10);

  /// Logarithmically spaced bands between 60 Hz and the Nyquist frequency.
  List<double> _analyze() {
    final real = Float64List(windowSize);
    final imag = Float64List(windowSize);
    for (var i = 0; i < windowSize; i++) {
      // Hann window, to limit leakage between bands.
      real[i] = _window[i] * (0.5 - 0.5 * cos(2 * pi * i / (windowSize - 1)));
    }
    _fft(real, imag);

    final binHz = sampleRate / windowSize;
    final top = sampleRate / 2;
    const bottom = 60.0;
    var from = max(1, (bottom / binHz).floor());
    return List<double>.generate(bandCount, (band) {
      final edge = bottom * pow(top / bottom, (band + 1) / bandCount);
      final to = min(windowSize ~/ 2, max(from + 1, (edge / binHz).round()));
      var strongest = 0.0;
      for (var bin = from; bin < to; bin++) {
        // A full-scale sine reads as 1.0 (the Hann window halves the sum).
        final magnitude = sqrt(real[bin] * real[bin] + imag[bin] * imag[bin]) / (windowSize / 4);
        strongest = max(strongest, magnitude);
      }
      from = min(to, windowSize ~/ 2 - 1);
      return _toDb(strongest);
    });
  }

  /// In-place radix-2 fast Fourier transform.
  static void _fft(Float64List real, Float64List imag) {
    final n = real.length;
    for (var i = 1, j = 0; i < n; i++) {
      var bit = n >> 1;
      for (; j & bit != 0; bit >>= 1) {
        j ^= bit;
      }
      j ^= bit;
      if (i < j) {
        final r = real[i], m = imag[i];
        real[i] = real[j];
        imag[i] = imag[j];
        real[j] = r;
        imag[j] = m;
      }
    }
    for (var length = 2; length <= n; length <<= 1) {
      final angle = -2 * pi / length;
      final stepReal = cos(angle), stepImag = sin(angle);
      for (var start = 0; start < n; start += length) {
        var wr = 1.0, wi = 0.0;
        for (var k = 0; k < length ~/ 2; k++) {
          final a = start + k, b = a + length ~/ 2;
          final tr = real[b] * wr - imag[b] * wi;
          final ti = real[b] * wi + imag[b] * wr;
          real[b] = real[a] - tr;
          imag[b] = imag[a] - ti;
          real[a] += tr;
          imag[a] += ti;
          final next = wr * stepReal - wi * stepImag;
          wi = wr * stepImag + wi * stepReal;
          wr = next;
        }
      }
    }
  }
}
