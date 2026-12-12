import 'dart:async';
import 'package:just_audio/just_audio.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class FocusAudioService {
  FocusAudioService({AudioPlayer Function()? playerFactory})
      : _playerFactory = playerFactory ?? AudioPlayer.new;

  static const String ambientAssetPath = 'assets/audio/calm_ambient.wav';

  final AudioPlayer Function() _playerFactory;
  AudioPlayer? _player;
  bool _isRainPlaying = false;
  bool _desiredPlaying = false;
  bool _rainAssetLoaded = false;
  Future<void>? _loadFuture;
  int _opSeq = 0;
  bool _isWakelockEnabled = false;

  bool get isRainPlaying => _isRainPlaying;

  AudioPlayer _ensurePlayer() => _player ??= _playerFactory();

  Future<void> _loadAmbientAsset(AudioPlayer player) async {
    try {
      await player.setAsset(ambientAssetPath);
      await player.setLoopMode(LoopMode.one);
      await player.setVolume(0.45);
      _rainAssetLoaded = true;
    } finally {
      _loadFuture = null;
    }
  }

  Future<void> setRainSound(bool enabled) async {
    final opId = ++_opSeq;
    _desiredPlaying = enabled;
    _isRainPlaying = enabled;

    try {
      if (!enabled) {
        await _player?.pause();
        if (opId != _opSeq || _desiredPlaying) return;
        await _loadFuture?.catchError((_) {});
        if (opId != _opSeq || _desiredPlaying) return;
        await _player?.pause();
        return;
      }

      final player = _ensurePlayer();
      if (!_rainAssetLoaded) {
        _loadFuture ??= _loadAmbientAsset(player);
        await _loadFuture;
      }

      if (opId != _opSeq || !_desiredPlaying) return;

      if (!player.playing) {
        // In just_audio, play() completes only when playback stops/finishes; never await with LoopMode.one.
        unawaited(player.play().catchError((_) {}));
      }
    } catch (_) {
      if (opId == _opSeq) {
        _isRainPlaying = false;
        _desiredPlaying = false;
      }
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
    _opSeq++;
    _desiredPlaying = false;
    _isRainPlaying = false;
    if (_isWakelockEnabled) {
      await WakelockPlus.disable();
      _isWakelockEnabled = false;
    }
    await _player?.dispose();
    _player = null;
    _rainAssetLoaded = false;
    _loadFuture = null;
  }
}
