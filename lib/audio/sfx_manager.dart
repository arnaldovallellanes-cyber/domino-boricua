import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum DominoSfx {
  tileSlam([
    'assets/sfx/tile_slam_1.wav',
    'assets/sfx/tile_slam_2.wav',
  ]),
  tileTap([
    'assets/sfx/tile_tap_1.wav',
    'assets/sfx/tile_tap_2.wav',
    'assets/sfx/tile_tap_3.wav',
  ]),
  shuffle(['assets/sfx/shuffle.wav']),
  knockPass(['assets/sfx/knock_pass.wav']),
  capicuFanfare(['assets/sfx/capicu_fanfare.wav']),
  tranque(['assets/sfx/tranque.wav']),
  victory(['assets/sfx/victory.wav']);

  const DominoSfx(this.assetPaths);
  final List<String> assetPaths;
}

/// Cross-platform (Android SoundPool + iOS AVAudioPlayer) real domino SFX engine
/// with randomized acoustic variations and natural pitch micro-variation.
class SfxManager extends ChangeNotifier {
  SfxManager._();

  static final SfxManager instance = SfxManager._();

  static const MethodChannel _channel = MethodChannel('com.dominopr/sfx');

  final Random _rng = Random();
  bool _muted = false;
  bool _preloaded = false;

  bool get muted => _muted;

  void toggleMute() {
    _muted = !_muted;
    notifyListeners();
  }

  Future<void> preloadAll() async {
    if (_preloaded) return;
    _preloaded = true;
    try {
      final allAssets = [
        for (final s in DominoSfx.values) ...s.assetPaths,
      ];
      await _channel.invokeMethod<void>('preload', {'assets': allAssets});
    } catch (_) {
      // Safe no-op in headless/test environments without native audio bridge.
    }
  }

  Future<void> play(DominoSfx sfx, {double volume = 1.0}) async {
    if (_muted) return;
    final variants = sfx.assetPaths;
    final asset = variants.length == 1
        ? variants.first
        : variants[_rng.nextInt(variants.length)];

    // Subtle ±5% playback rate jitter on tile hits prevents robotic repetition.
    final jitter = (sfx == DominoSfx.tileSlam || sfx == DominoSfx.tileTap)
        ? (0.95 + _rng.nextDouble() * 0.10)
        : 1.0;

    try {
      await _channel.invokeMethod<void>('play', {
        'asset': asset,
        'volume': volume.clamp(0.0, 1.0),
        'rate': jitter,
      });
    } catch (_) {
      // Safe no-op in tests or unsupported platforms.
    }
  }
}
