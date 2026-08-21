import 'package:just_audio/just_audio.dart';

class PlayerService {
  PlayerService._();

  static final PlayerService instance = PlayerService._();

  final AudioPlayer _player = AudioPlayer();

  AudioPlayer get player => _player;

  Future<void> playTestAudio() async {
    const testUrl =
        'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3';

    try {
      print('TEST: Loading audio...');

      await _player.stop();

      await _player.setAudioSource(AudioSource.uri(Uri.parse(testUrl)));

      print('TEST: Audio loaded');

      await _player.play();

      print('TEST: Playback started');
    } catch (e, stackTrace) {
      print('TEST PLAYBACK ERROR: $e');
      print(stackTrace);
      rethrow;
    }
  }

  Future<void> playUrl(String url, {Map<String, String>? headers}) async {
    try {
      await _player.stop();

      await _player.setAudioSource(
        AudioSource.uri(Uri.parse(url), headers: headers),
      );

      await _player.play();
    } catch (e) {
      print('PLAYER SERVICE ERROR: $e');
      rethrow;
    }
  }

  Future<void> pause() async {
    await _player.pause();
  }

  Future<void> resume() async {
    await _player.play();
  }

  Future<void> stop() async {
    await _player.stop();
  }

  Future<void> dispose() async {
    await _player.dispose();
  }
}
