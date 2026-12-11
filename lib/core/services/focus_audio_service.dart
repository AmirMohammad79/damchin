import 'package:just_audio/just_audio.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class FocusAudioService {
  AudioPlayer? _player;
  bool _isRainPlaying = false;
  bool _rainAssetLoaded = false;
  bool _isWakelockEnabled = false;

  bool get isRainPlaying => _isRainPlaying;

  AudioPlayer _ensurePlayer() => _player ??= AudioPlayer();

  Future<void> setRainSound(bool enabled) async {
    if (enabled == _isRainPlaying) return;
    try {
      if (enabled) {
        final player = _ensurePlayer();
        if (!_rainAssetLoaded) {
          await player.setAsset('assets/audio/rain_loop.wav');
          await player.setLoopMode(LoopMode.one);
          await player.setVolume(0.55);
          _rainAssetLoaded = true;
        }
        await player.play();
        _isRainPlaying = true;
      } else {
        await _player?.pause();
        _isRainPlaying = false;
      }
    } catch (_) {
      _isRainPlaying = false;
    }
  }

  Future<void> setKeepScreenAwake(bool enabled) async {
    if (enabled == _isWakelockEnabled) return;
    try {
      await WakelockPlus.toggle(enable: enabled);
      _isWakelockEnabled = enabled;
    } catch (_) {}
  }

  Future<void> dispose() async {
    if (_isWakelockEnabled) {
      await WakelockPlus.disable();
      _isWakelockEnabled = false;
    }
    await _player?.dispose();
    _player = null;
    _rainAssetLoaded = false;
  }
}
