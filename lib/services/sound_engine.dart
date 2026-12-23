import 'dart:math' as math;
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';

/// Synthesizes crisp, zero-asset optical/crystalline WAV chimes in memory
/// and plays them offline via [AudioPlayer].
class SoundEngine {
  static final SoundEngine instance = SoundEngine._();

  static const int _sampleRate = 22050;

  late final Uint8List _rotateWav;
  late final Uint8List _moveWav;
  late final Uint8List _targetLitWav;
  late final Uint8List _victoryWav;
  late final Uint8List _undoWav;
  late final Uint8List _hintWav;
  late final Uint8List _invalidWav;

  bool enabled = true;
  bool _initialized = false;
  final List<AudioPlayer> _pool = [];
  int _poolIndex = 0;

  SoundEngine._() {
    _rotateWav = _buildSweepWav(
      durationMs: 75,
      startFreq: 840,
      endFreq: 1180,
      volume: 0.28,
      harmonicMix: 0.25,
    );
    _moveWav = _buildSweepWav(
      durationMs: 90,
      startFreq: 490,
      endFreq: 660,
      volume: 0.26,
      harmonicMix: 0.18,
    );
    _targetLitWav = _buildChordWav(
      durationMs: 220,
      freqs: const [1046.5, 1567.98], // C6 + G6 crystalline bell
      volume: 0.24,
    );
    _victoryWav = _buildArpeggioWav(
      notes: const [523.25, 659.25, 783.99, 987.77, 1174.66], // Cmaj9
      noteDurationMs: 110,
      tailMs: 220,
      volume: 0.28,
    );
    _undoWav = _buildSweepWav(
      durationMs: 75,
      startFreq: 540,
      endFreq: 370,
      volume: 0.22,
      harmonicMix: 0.12,
    );
    _hintWav = _buildArpeggioWav(
      notes: const [783.99, 1046.5],
      noteDurationMs: 85,
      tailMs: 110,
      volume: 0.22,
    );
    _invalidWav = _buildSweepWav(
      durationMs: 85,
      startFreq: 210,
      endFreq: 135,
      volume: 0.25,
      harmonicMix: 0.35,
    );
  }

  void _ensurePool() {
    if (_initialized) return;
    _initialized = true;
    try {
      for (int i = 0; i < 4; i++) {
        final player = AudioPlayer();
        player.setReleaseMode(ReleaseMode.stop);
        _pool.add(player);
      }
    } catch (_) {
      // Headless / test environment without platform audio bindings.
      _pool.clear();
    }
  }

  Future<void> _playBytes(Uint8List wav) async {
    if (!enabled) return;
    _ensurePool();
    if (_pool.isEmpty) return;
    try {
      final player = _pool[_poolIndex % _pool.length];
      _poolIndex++;
      await player.stop();
      await player.play(BytesSource(wav, mimeType: 'audio/wav'));
    } catch (_) {
      // Ignore audio errors gracefully on unsupported/headless hosts.
    }
  }

  void playRotate() => _playBytes(_rotateWav);
  void playMove() => _playBytes(_moveWav);
  void playTargetLit() => _playBytes(_targetLitWav);
  void playVictory() => _playBytes(_victoryWav);
  void playUndo() => _playBytes(_undoWav);
  void playHint() => _playBytes(_hintWav);
  void playInvalid() => _playBytes(_invalidWav);

  // ---------------------------------------------------------------------------
  // Pure-Dart PCM16 mono WAV synthesizer helpers
  // ---------------------------------------------------------------------------

  static Uint8List _buildSweepWav({
    required int durationMs,
    required double startFreq,
    required double endFreq,
    required double volume,
    double harmonicMix = 0.2,
  }) {
    final numSamples = (_sampleRate * durationMs / 1000).round();
    final samples = Int16List(numSamples);
    double phase = 0.0;

    for (int i = 0; i < numSamples; i++) {
      final t = i / numSamples;
      final freq = startFreq + (endFreq - startFreq) * t;
      phase += 2 * math.pi * freq / _sampleRate;
      final attack = math.min(1.0, i / (_sampleRate * 0.006));
      final decay = math.exp(-4.8 * t);
      final wave = (1 - harmonicMix) * math.sin(phase) +
          harmonicMix * math.sin(phase * 2.0);
      final value = (wave * attack * decay * volume * 32767).round();
      samples[i] = value.clamp(-32767, 32767);
    }
    return _encodePcm16Wav(samples);
  }

  static Uint8List _buildChordWav({
    required int durationMs,
    required List<double> freqs,
    required double volume,
  }) {
    final numSamples = (_sampleRate * durationMs / 1000).round();
    final samples = Int16List(numSamples);
    final invCount = 1.0 / freqs.length;

    for (int i = 0; i < numSamples; i++) {
      final t = i / numSamples;
      final sec = i / _sampleRate;
      final attack = math.min(1.0, sec / 0.008);
      final decay = math.exp(-4.2 * t);
      double sum = 0.0;
      for (final f in freqs) {
        sum += math.sin(2 * math.pi * f * sec);
      }
      final value = (sum * invCount * attack * decay * volume * 32767).round();
      samples[i] = value.clamp(-32767, 32767);
    }
    return _encodePcm16Wav(samples);
  }

  static Uint8List _buildArpeggioWav({
    required List<double> notes,
    required int noteDurationMs,
    required int tailMs,
    required double volume,
  }) {
    final totalMs = notes.length * noteDurationMs + tailMs;
    final numSamples = (_sampleRate * totalMs / 1000).round();
    final mix = Float64List(numSamples);

    for (int n = 0; n < notes.length; n++) {
      final startSample = (_sampleRate * n * noteDurationMs / 1000).round();
      final noteLen = (_sampleRate * (noteDurationMs + tailMs) / 1000).round();
      final freq = notes[n];

      for (int j = 0; j < noteLen && (startSample + j) < numSamples; j++) {
        final sec = j / _sampleRate;
        final t = j / noteLen;
        final attack = math.min(1.0, sec / 0.008);
        final decay = math.exp(-4.4 * t);
        final sample = (0.8 * math.sin(2 * math.pi * freq * sec) +
                0.2 * math.sin(2 * math.pi * freq * 2 * sec)) *
            attack *
            decay *
            volume;
        mix[startSample + j] += sample;
      }
    }

    final samples = Int16List(numSamples);
    for (int i = 0; i < numSamples; i++) {
      final v = (mix[i].clamp(-0.95, 0.95) * 32767).round();
      samples[i] = v.clamp(-32767, 32767);
    }
    return _encodePcm16Wav(samples);
  }

  static Uint8List _encodePcm16Wav(Int16List samples) {
    final dataSize = samples.length * 2;
    final buffer = ByteData(44 + dataSize);

    void writeAscii(int offset, String s) {
      for (int i = 0; i < s.length; i++) {
        buffer.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little); // PCM header size
    buffer.setUint16(20, 1, Endian.little); // PCM format
    buffer.setUint16(22, 1, Endian.little); // Mono
    buffer.setUint32(24, _sampleRate, Endian.little);
    buffer.setUint32(28, _sampleRate * 2, Endian.little); // Byte rate
    buffer.setUint16(32, 2, Endian.little); // Block align
    buffer.setUint16(34, 16, Endian.little); // Bits per sample
    writeAscii(36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);

    for (int i = 0; i < samples.length; i++) {
      buffer.setInt16(44 + i * 2, samples[i], Endian.little);
    }
    return buffer.buffer.asUint8List();
  }
}
