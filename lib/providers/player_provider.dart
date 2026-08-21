import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/song.dart';
import '../services/player_service.dart';
import '../services/youtube_service.dart';

class PlayerProvider extends ChangeNotifier {
  final PlayerService _playerService = PlayerService.instance;

  Song? _currentSong;

  List<Song> _queue = [];
  int _currentIndex = -1;

  bool _isLoading = false;
  bool _isPlaying = false;

  // Prevent the completed stream from triggering
  // multiple auto-next operations.
  bool _isAutoAdvancing = false;

  String? _error;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;

  // =========================
  // GETTERS
  // =========================

  Song? get currentSong => _currentSong;

  List<Song> get queue => List.unmodifiable(_queue);

  int get currentIndex => _currentIndex;

  bool get isLoading => _isLoading;

  bool get isPlaying => _isPlaying;

  String? get error => _error;

  Duration get position => _position;

  Duration get duration => _duration;

  bool get hasNext {
    return _currentIndex >= 0 && _currentIndex < _queue.length - 1;
  }

  bool get hasPrevious {
    return _currentIndex > 0 && _currentIndex < _queue.length;
  }

  PlayerProvider() {
    _listenToPlayer();
  }

  // =========================
  // PLAYER LISTENERS
  // =========================

  void _listenToPlayer() {
    _playerStateSubscription = _playerService.player.playerStateStream.listen((
      state,
    ) async {
      _isPlaying = state.playing;

      if (state.processingState == ProcessingState.completed) {
        _isPlaying = false;

        debugPrint('==============================');
        debugPrint('SONG COMPLETED');
        debugPrint('Current index: $_currentIndex');
        debugPrint('Queue length: ${_queue.length}');
        debugPrint('Has next: $hasNext');
        debugPrint('Auto advancing: $_isAutoAdvancing');
        debugPrint('==============================');

        if (hasNext && !_isAutoAdvancing) {
          _isAutoAdvancing = true;

          try {
            await _playAtIndex(_currentIndex + 1);
          } catch (e, stackTrace) {
            debugPrint('AUTO NEXT ERROR: $e');
            debugPrintStack(stackTrace: stackTrace);
          } finally {
            _isAutoAdvancing = false;
          }
        }

        notifyListeners();
        return;
      }

      notifyListeners();
    });

    _positionSubscription = _playerService.player.positionStream.listen((
      position,
    ) {
      _position = position;
      notifyListeners();
    });

    _durationSubscription = _playerService.player.durationStream.listen((
      duration,
    ) {
      _duration = duration ?? Duration.zero;
      notifyListeners();
    });
  }

  // =========================
  // PLAY ENTIRE PLAYLIST
  // =========================

  Future<void> playPlaylist(List<Song> songs) async {
    if (songs.isEmpty) return;

    _queue = List.from(songs);

    await _playAtIndex(0);
  }

  // =========================
  // PLAY SONG FROM PLAYLIST
  // =========================

  Future<void> playFromPlaylist({
    required Song song,
    required List<Song> playlistSongs,
  }) async {
    if (playlistSongs.isEmpty) return;

    _queue = List.from(playlistSongs);

    final index = _queue.indexWhere((item) => item.id == song.id);

    if (index == -1) return;

    await _playAtIndex(index);
  }

  // =========================
  // NORMAL PLAY SONG
  // =========================

  Future<void> playSong(Song song, {List<Song>? queue}) async {
    if (queue != null && queue.isNotEmpty) {
      _queue = List.from(queue);

      final index = _queue.indexWhere((item) => item.id == song.id);

      if (index != -1) {
        await _playAtIndex(index);
        return;
      }
    }

    // Normal song play = fresh one-song queue.
    _queue = [song];

    await _playAtIndex(0);
  }

  // =========================
  // INTERNAL PLAY BY INDEX
  // =========================

  Future<void> _playAtIndex(int index) async {
    if (index < 0 || index >= _queue.length) {
      debugPrint('Invalid queue index: $index');
      return;
    }

    final song = _queue[index];

    try {
      _currentIndex = index;
      _currentSong = song;

      _isLoading = true;
      _isPlaying = false;
      _error = null;

      _position = Duration.zero;
      _duration = Duration.zero;

      notifyListeners();

      debugPrint('==============================');
      debugPrint('PLAYING SONG');
      debugPrint('Song: ${song.title}');
      debugPrint('Index: $_currentIndex');
      debugPrint('Queue length: ${_queue.length}');
      debugPrint('==============================');

      final audioUrl = YoutubeService.instance.getAudioUrl(song.id);

      await _playerService.playUrl(audioUrl);

      debugPrint('Playback started: ${song.title}');
    } catch (e, stackTrace) {
      debugPrint('PLAYER PROVIDER ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      _error = e.toString();
      _isPlaying = false;

      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // =========================
  // NEXT SONG
  // =========================

  Future<void> playNext() async {
    if (!hasNext) {
      debugPrint('No next song available');
      return;
    }

    await _playAtIndex(_currentIndex + 1);
  }

  // =========================
  // PREVIOUS SONG
  // =========================

  Future<void> playPrevious() async {
    // If more than 5 seconds into the song,
    // restart the current song.
    if (_position.inSeconds > 5) {
      await seek(Duration.zero);
      return;
    }

    // If this is the first song,
    // restart it.
    if (!hasPrevious) {
      await seek(Duration.zero);
      return;
    }

    await _playAtIndex(_currentIndex - 1);
  }

  // =========================
  // PLAY / PAUSE
  // =========================

  Future<void> pause() async {
    if (!_isPlaying) return;

    await _playerService.pause();
  }

  Future<void> resume() async {
    if (_currentSong == null) return;

    await _playerService.resume();
  }

  Future<void> togglePlayPause() async {
    if (_currentSong == null) return;

    if (_isPlaying) {
      await pause();
    } else {
      await resume();
    }
  }

  // =========================
  // SEEK
  // =========================

  Future<void> seek(Duration position) async {
    await _playerService.player.seek(position);
  }

  // =========================
  // STOP
  // =========================

  Future<void> stop() async {
    await _playerService.stop();

    _currentSong = null;
    _queue = [];
    _currentIndex = -1;

    _isPlaying = false;
    _isLoading = false;

    _position = Duration.zero;
    _duration = Duration.zero;

    notifyListeners();
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();

    super.dispose();
  }
}
