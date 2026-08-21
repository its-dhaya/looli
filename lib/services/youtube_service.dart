import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../models/song.dart';

class YoutubeService {
  YoutubeService._();

  static final YoutubeService instance = YoutubeService._();

  final YoutubeExplode _yt = YoutubeExplode();

  static const String _backendUrl = 'http://192.168.0.100:3000';

  Future<List<Song>> searchSongs(String query) async {
    if (query.trim().isEmpty) {
      return [];
    }

    try {
      final results = await _yt.search.search(query);

      return results
          .whereType<Video>()
          .map(
            (video) => Song(
              id: video.id.value,
              title: video.title,
              artist: video.author,
              thumbnailUrl: video.thumbnails.highResUrl,
              durationSeconds: video.duration?.inSeconds ?? 0,
            ),
          )
          .toList();
    } catch (e) {
      throw Exception('Failed to search songs: $e');
    }
  }

  String getAudioUrl(String videoId) {
    return '$_backendUrl/audio/$videoId';
  }

  void dispose() {
    _yt.close();
  }
}
