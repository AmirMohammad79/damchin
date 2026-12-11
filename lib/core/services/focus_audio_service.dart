import 'package:just_audio/just_audio.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class FocusAudioService {
  final AudioPlayer _player = AudioPlayer();
  bool _isRainPlaying = false;

  bool get isRainPlaying => _isRainPlaying;

  Future<void> setRainSound(bool enabled) async {
    if (enabled == _isRainPlaying) return;
    try {
      if (enabled) {
        await _player.setAsset('assets/audio/rain_loop.wav');
        await _player.setLoopMode(LoopMode.one);
        await _player.setVolume(0.55);
        await _player.play();
        _isRainPlaying = true;
      } else {
        await _player.pause();
        _isRainPlaying = false;
      }
    } catch (_) {
      _isRainPlaying = false;
    }
  }

  Future<void> setKeepScreenAwake(bool enabled) async {
    try {
      await WakelockPlus.toggle(enable: enabled);
    } catch (_) {}
  }

  Future<void> dispose() async {
    await WakelockPlus.disable();
    await _player.dispose();
  }
}
