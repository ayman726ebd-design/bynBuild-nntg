import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../constants/app_constants.dart';
import '../models/sermon.dart';
import 'audio_files.dart';
import 'prefs_service.dart';

enum SermonRepeatMode { off, one, all }

class AudioController extends ChangeNotifier {
  AudioController({
    required PrefsService prefs,
    required AudioFiles audioFiles,
  })  : _prefs = prefs,
        _audioFiles = audioFiles,
        _player = AudioPlayer(handleInterruptions: false);

  static const List<double> speedOptions = <double>[0.75, 1.0, 1.25, 1.5, 2.0];
  static const List<int> sleepTimerOptionsMinutes = <int>[15, 30, 60];

  final PrefsService _prefs;
  final AudioFiles _audioFiles;
  final AudioPlayer _player;

  final ValueNotifier<String?> errorMessage = ValueNotifier<String?>(null);

  List<Sermon> _queue = const <Sermon>[];
  Sermon? _currentSermon;
  SermonRepeatMode _repeatMode = SermonRepeatMode.off;
  double _speed = 1.0;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _wasPlayingBeforeInterruption = false;
  bool _handlingCompletion = false;

  Timer? _positionSaveTimer;
  Timer? _sleepTimer;
  DateTime? _sleepTimerEndsAt;
  Timer? _sleepCountdownTicker;

  final List<StreamSubscription<dynamic>> _subscriptions =
      <StreamSubscription<dynamic>>[];

  Sermon? get currentSermon => _currentSermon;
  SermonRepeatMode get repeatMode => _repeatMode;
  double get speed => _speed;
  Duration get position => _position;
  Duration get duration => _duration;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;

  Duration? get sleepTimerRemaining {
    if (_sleepTimerEndsAt == null) return null;
    final remaining = _sleepTimerEndsAt!.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Future<void> init() async {
    await _configureAudioSession();
    _listenToPlayer();
  }

  void updateQueue(List<Sermon> sermons) {
    _queue = List<Sermon>.unmodifiable(sermons);
  }

  Future<void> _configureAudioSession() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());

    _subscriptions.add(
      session.interruptionEventStream.listen((event) async {
        if (event.begin) {
          switch (event.type) {
            case AudioInterruptionType.duck:
              await _player.setVolume(0.3);
              break;
            case AudioInterruptionType.pause:
            case AudioInterruptionType.unknown:
              _wasPlayingBeforeInterruption = _player.playing;
              if (_player.playing) {
                await pause();
              }
              break;
          }
        } else {
          switch (event.type) {
            case AudioInterruptionType.duck:
              await _player.setVolume(1.0);
              break;
            case AudioInterruptionType.pause:
              if (_wasPlayingBeforeInterruption) {
                _wasPlayingBeforeInterruption = false;
                await _player.play();
              }
              break;
            case AudioInterruptionType.unknown:
              _wasPlayingBeforeInterruption = false;
              break;
          }
        }
      }),
    );

    _subscriptions.add(
      session.becomingNoisyEventStream.listen((_) {
        if (_player.playing) {
          pause();
        }
      }),
    );
  }

  void _listenToPlayer() {
    _subscriptions.add(
      _player.positionStream.listen((pos) {
        _position = pos;
        notifyListeners();
      }),
    );

    _subscriptions.add(
      _player.durationStream.listen((dur) {
        _duration = dur ?? Duration.zero;
        notifyListeners();
      }),
    );

    _subscriptions.add(
      _player.playerStateStream.listen((state) {
        _isPlaying = state.playing;
        _isBuffering = state.processingState == ProcessingState.loading ||
            state.processingState == ProcessingState.buffering;

        if (_isPlaying) {
          _startPositionSaver();
        } else {
          _stopPositionSaver();
        }

        if (state.processingState == ProcessingState.completed &&
            !_handlingCompletion) {
          _onSermonCompleted();
        }
        notifyListeners();
      }),
    );
  }

  void _startPositionSaver() {
    _positionSaveTimer ??= Timer.periodic(const Duration(seconds: 10), (_) {
      persistPositionNow();
    });
  }

  void _stopPositionSaver() {
    _positionSaveTimer?.cancel();
    _positionSaveTimer = null;
  }

  Future<void> persistPositionNow() async {
    final sermon = _currentSermon;
    if (sermon == null) return;
    await _prefs.savePosition(sermon.n, _player.position);
  }

  /// Plays a bundled offline sermon directly from local storage.
  Future<void> playSermon(
    Sermon sermon, {
    bool ignoreSavedPosition = false,
  }) async {
    if (_currentSermon?.n == sermon.n &&
        _player.processingState != ProcessingState.idle) {
      await togglePlayPause();
      return;
    }

    if (_currentSermon != null && _currentSermon!.n != sermon.n) {
      await persistPositionNow();
    }

    _handlingCompletion = false;
    _currentSermon = sermon;
    _position = Duration.zero;
    _duration = Duration.zero;
    _isBuffering = true;
    notifyListeners();

    final savedPos = ignoreSavedPosition
        ? Duration.zero
        : _prefs.getSavedPosition(sermon.n);

    try {
      final AudioSource source = await _buildSourceFor(sermon);
      final session = await AudioSession.instance;
      await session.setActive(true);

      await _player.setAudioSource(source, initialPosition: savedPos);
      await _player.setSpeed(_speed);
      await _player.play();
    } catch (_) {
      _isBuffering = false;
      notifyListeners();
      _emitError(AppConstants.playbackErrorMessage);
    }
  }

  Future<AudioSource> _buildSourceFor(Sermon sermon) async {
    final tag = MediaItem(
      id: sermon.n.toString(),
      title: sermon.title,
      artist: AppConstants.sheikhName,
      album: AppConstants.appTitle,
    );

    final file = await _audioFiles.ensureLocalFile(sermon);
    return AudioSource.file(file.path, tag: tag);
  }

  Future<void> togglePlayPause() async {
    if (_currentSermon == null) return;
    if (_player.playing) {
      await pause();
    } else {
      try {
        final session = await AudioSession.instance;
        await session.setActive(true);
        if (_player.processingState == ProcessingState.idle) {
          await playSermon(_currentSermon!);
        } else {
          await _player.play();
        }
      } catch (_) {
        _emitError(AppConstants.playbackErrorMessage);
      }
    }
  }

  Future<void> pause() async {
    await _player.pause();
    await persistPositionNow();
  }

  Future<void> stop() async {
    await persistPositionNow();
    await _player.stop();
  }

  Future<void> seek(Duration target) async {
    final maxDur = _duration > Duration.zero ? _duration : target;
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > maxDur ? maxDur : target);
    await _player.seek(clamped);
    await persistPositionNow();
  }

  Future<void> seekBySeconds(int deltaSeconds) async {
    await seek(_position + Duration(seconds: deltaSeconds));
  }

  Future<void> playNext({bool wrap = true}) async {
    if (_queue.isEmpty || _currentSermon == null) return;
    final index = _queue.indexWhere((s) => s.n == _currentSermon!.n);
    if (index == -1) return;
    if (!wrap && index + 1 >= _queue.length) {
      await _player.pause();
      await _player.seek(Duration.zero);
      return;
    }
    final nextIndex = (index + 1) % _queue.length;
    await playSermon(_queue[nextIndex]);
  }

  Future<void> playPrevious() async {
    if (_queue.isEmpty || _currentSermon == null) return;
    final index = _queue.indexWhere((s) => s.n == _currentSermon!.n);
    if (index == -1) return;
    final prevIndex = (index - 1 + _queue.length) % _queue.length;
    await playSermon(_queue[prevIndex]);
  }

  void cycleRepeatMode() {
    switch (_repeatMode) {
      case SermonRepeatMode.off:
        _repeatMode = SermonRepeatMode.one;
        break;
      case SermonRepeatMode.one:
        _repeatMode = SermonRepeatMode.all;
        break;
      case SermonRepeatMode.all:
        _repeatMode = SermonRepeatMode.off;
        break;
    }
    notifyListeners();
  }

  Future<void> cycleSpeed() async {
    final idx = speedOptions.indexOf(_speed);
    _speed = speedOptions[(idx + 1) % speedOptions.length];
    await _player.setSpeed(_speed);
    notifyListeners();
  }

  void setSleepTimer(int? minutes) {
    _sleepTimer?.cancel();
    _sleepCountdownTicker?.cancel();
    _sleepTimer = null;
    _sleepCountdownTicker = null;
    _sleepTimerEndsAt = null;

    if (minutes != null && minutes > 0) {
      final duration = Duration(minutes: minutes);
      _sleepTimerEndsAt = DateTime.now().add(duration);
      _sleepTimer = Timer(duration, () async {
        _sleepTimerEndsAt = null;
        _sleepCountdownTicker?.cancel();
        await pause();
        notifyListeners();
      });
      _sleepCountdownTicker = Timer.periodic(const Duration(seconds: 30), (_) {
        notifyListeners();
      });
    }
    notifyListeners();
  }

  Future<void> _onSermonCompleted() async {
    _handlingCompletion = true;
    try {
      final finished = _currentSermon;
      if (finished != null) {
        await _prefs.clearPosition(finished.n);
      }

      switch (_repeatMode) {
        case SermonRepeatMode.one:
          await _player.seek(Duration.zero);
          await _player.play();
          break;
        case SermonRepeatMode.all:
          await playNext(wrap: true);
          break;
        case SermonRepeatMode.off:
          await playNext(wrap: false);
          break;
      }
    } finally {
      _handlingCompletion = false;
    }
  }

  void _emitError(String message) {
    errorMessage.value = null;
    errorMessage.value = message;
  }

  @override
  void dispose() {
    _stopPositionSaver();
    _sleepTimer?.cancel();
    _sleepCountdownTicker?.cancel();
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    errorMessage.dispose();
    _player.dispose();
    super.dispose();
  }
}
