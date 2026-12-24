import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum DominoSfx {
  tileSlam('assets/sfx/tile_slam.wav'),
  tileTap('assets/sfx/tile_tap.wav'),
  shuffle('assets/sfx/shuffle.wav'),
  knockPass('assets/sfx/knock_pass.wav'),
  capicuFanfare('assets/sfx/capicu_fanfare.wav'),
  tranque('assets/sfx/tranque.wav'),
  victory('assets/sfx/victory.wav');

  const DominoSfx(this.assetPath);
  final String assetPath;
}

/// Cross-platform (Android SoundPool + iOS AVAudioPlayer) real domino SFX engine.
class SfxManager extends ChangeNotifier {
  SfxManager._();

  static final SfxManager instance = SfxManager._();

  static const MethodChannel _channel = MethodChannel('com.dominopr/sfx');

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
      await _channel.invokeMethod<void>('preload', {
        'assets': [for (final s in DominoSfx.values) s.assetPath],
      });
    } catch (_) {
      // Safe no-op in headless/test environments without native audio bridge.
    }
  }

  Future<void> play(DominoSfx sfx, {double volume = 1.0}) async {
    if (_muted) return;
    try {
      await _channel.invokeMethod<void>('play', {
        'asset': sfx.assetPath,
        'volume': volume.clamp(0.0, 1.0),
      });
    } catch (_) {
      // Safe no-op in tests or unsupported platforms.
    }
  }
}
