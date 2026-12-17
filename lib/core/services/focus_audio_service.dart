import 'dart:async';
import 'package:just_audio/just_audio.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class FocusAudioService {
  FocusAudioService({
    AudioPlayer Function()? playerFactory,
    Future<void> Function(bool enable)? wakelockToggle,
  })  : _playerFactory = playerFactory ?? AudioPlayer.new,
        _wakelockToggle =
            wakelockToggle ?? ((enable) => WakelockPlus.toggle(enable: enable));

  static const String ambientAssetPath = 'assets/audio/calm_ambient.wav';

  final AudioPlayer Function() _playerFactory;
  final Future<void> Function(bool enable) _wakelockToggle;
  AudioPlayer? _player;
  bool _isRainPlaying = false;
  bool _desiredPlaying = false;
  bool _rainAssetLoaded = false;
  Future<void>? _loadFuture;
  int _opSeq = 0;
  bool _isWakelockEnabled = false;
  bool _desiredWakelock = false;
  int _wakelockSeq = 0;
  Future<void>? _wakelockPending;

  bool get isRainPlaying => _isRainPlaying;
  bool get isWakelockEnabled => _isWakelockEnabled;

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
    final seq = ++_wakelockSeq;
    _desiredWakelock = enabled;
    if (enabled == _isWakelockEnabled && _wakelockPending == null) return;

    final prev = _wakelockPending;
    final op = () async {
      if (prev != null) {
        await prev.catchError((_) {});
      }
      if (seq != _wakelockSeq) return;
      final target = _desiredWakelock;
      if (target == _isWakelockEnabled) return;
      try {
        await _wakelockToggle(target);
        _isWakelockEnabled = target;
      } catch (_) {}
    }();
    _wakelockPending = op;
    await op;
    if (identical(_wakelockPending, op)) {
      _wakelockPending = null;
    }
  }

  Future<void> dispose() async {
    _opSeq++;
    _wakelockSeq++;
    _desiredPlaying = false;
    _isRainPlaying = false;
    _desiredWakelock = false;
    if (_isWakelockEnabled || _wakelockPending != null) {
      await _wakelockPending?.catchError((_) {});
      if (_isWakelockEnabled) {
        try {
          await _wakelockToggle(false);
        } catch (_) {}
        _isWakelockEnabled = false;
      }
    }
    await _player?.dispose();
    _player = null;
    _rainAssetLoaded = false;
    _loadFuture = null;
  }
}
