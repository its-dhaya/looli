import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/playlist.dart';
import '../../models/song.dart';
import '../../providers/player_provider.dart';

class PlaylistDetailsScreen extends StatelessWidget {
  final Playlist playlist;

  const PlaylistDetailsScreen({super.key, required this.playlist});

  // =========================
  // PLAY SELECTED SONG
  // =========================

  Future<void> _playSong(BuildContext context, Song song) async {
    try {
      await context.read<PlayerProvider>().playSong(
        song,
        queue: playlist.songs,
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Playback failed: $e')));
    }
  }

  // =========================
  // PLAY ALL
  // =========================

  Future<void> _playAll(BuildContext context) async {
    if (playlist.songs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This playlist has no songs')),
      );
      return;
    }

    try {
      final firstSong = playlist.songs.first;

      await context.read<PlayerProvider>().playSong(
        firstSong,
        queue: playlist.songs,
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Playback failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();

    final songCount = playlist.songs.length;

    return Scaffold(
      backgroundColor: Colors.black,

      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,

        title: Text(
          playlist.name,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: Column(
        children: [
          // =========================
          // PLAYLIST HEADER
          // =========================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),

            child: Column(
              children: [
                Container(
                  width: 120,
                  height: 120,

                  decoration: BoxDecoration(
                    color: const Color(0xFF39FF14).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),

                  child: const Icon(
                    Icons.queue_music,
                    color: Color(0xFF39FF14),
                    size: 65,
                  ),
                ),

                const SizedBox(height: 20),

                Text(
                  playlist.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  '$songCount ${songCount == 1 ? 'song' : 'songs'}',

                  style: const TextStyle(color: Colors.white54, fontSize: 14),
                ),

                const SizedBox(height: 24),

                // =========================
                // PLAY ALL BUTTON
                // =========================
                SizedBox(
                  width: double.infinity,
                  height: 52,

                  child: ElevatedButton.icon(
                    onPressed: playlist.songs.isEmpty
                        ? null
                        : () => _playAll(context),

                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF39FF14),
                      foregroundColor: Colors.black,
                      disabledBackgroundColor: Colors.white12,

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),

                    icon: const Icon(Icons.play_arrow),

                    label: const Text(
                      'PLAY ALL',

                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(color: Colors.white12, height: 1),

          // =========================
          // SONG LIST
          // =========================
          Expanded(
            child: playlist.songs.isEmpty
                ? const Center(
                    child: Text(
                      'No songs in this playlist',

                      style: TextStyle(color: Colors.white54, fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 8, bottom: 100),

                    itemCount: playlist.songs.length,

                    itemBuilder: (context, index) {
                      final song = playlist.songs[index];

                      final isCurrentSong = player.currentSong?.id == song.id;

                      return ListTile(
                        // Tapping anywhere on the song
                        // starts it and loads the FULL playlist
                        // as the queue.
                        onTap: () => _playSong(context, song),

                        leading: Stack(
                          alignment: Alignment.center,

                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),

                              child: Image.network(
                                song.thumbnailUrl,
                                width: 52,
                                height: 52,
                                fit: BoxFit.cover,

                                errorBuilder: (_, _, _) {
                                  return Container(
                                    width: 52,
                                    height: 52,

                                    color: const Color(0xFF181818),

                                    child: const Icon(
                                      Icons.music_note,
                                      color: Color(0xFF39FF14),
                                    ),
                                  );
                                },
                              ),
                            ),

                            if (isCurrentSong)
                              Container(
                                width: 52,
                                height: 52,

                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.55),
                                  borderRadius: BorderRadius.circular(8),
                                ),

                                child: Icon(
                                  player.isLoading
                                      ? Icons.hourglass_top
                                      : player.isPlaying
                                      ? Icons.pause
                                      : Icons.play_arrow,

                                  color: const Color(0xFF39FF14),
                                ),
                              ),
                          ],
                        ),

                        title: Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,

                          style: TextStyle(
                            color: isCurrentSong
                                ? const Color(0xFF39FF14)
                                : Colors.white,

                            fontWeight: isCurrentSong
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),

                        subtitle: Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,

                          style: const TextStyle(color: Colors.white54),
                        ),

                        trailing: Text(
                          '${index + 1}',

                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 15,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
