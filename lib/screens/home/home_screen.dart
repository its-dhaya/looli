import 'package:flutter/material.dart';
import 'package:looli/models/playlist.dart';
import 'package:looli/screens/playlists/playlists_screen.dart';
import 'package:looli/services/playlist_service.dart';
import 'package:looli/widgets/mini_player_bar.dart';
import 'package:provider/provider.dart';

import '../../models/song.dart';
import '../../providers/player_provider.dart';
import '../../services/auth_service.dart';
import '../../services/youtube_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<Song> _songs = [];

  bool _isLoading = false;
  String? _error;

  Future<void> _searchSongs() async {
    final query = _searchController.text.trim();

    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
      _songs = [];
    });

    try {
      final results = await YoutubeService.instance.searchSongs(query);

      if (!mounted) return;

      setState(() {
        _songs = results;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _playSong(Song song) async {
    try {
      await context.read<PlayerProvider>().playSong(song, queue: _songs);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Playback failed: $e')));
    }
  }

  Future<void> _signOut() async {
    await AuthService.instance.signOut();
  }

  Future<void> _showAddToPlaylistDialog(Song song) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF181818),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StreamBuilder<List<Playlist>>(
          stream: PlaylistService.instance.getPlaylists(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return SizedBox(
                height: 200,
                child: Center(
                  child: Text(
                    'Failed to load playlists',
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const SizedBox(
                height: 200,
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFF39FF14)),
                ),
              );
            }

            final playlists = snapshot.data!;

            if (playlists.isEmpty) {
              return const SizedBox(
                height: 200,
                child: Center(
                  child: Text(
                    'No playlists yet.\nCreate a playlist first.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
              );
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 20, bottom: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Add to Playlist',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: playlists.length,
                        itemBuilder: (context, index) {
                          final playlist = playlists[index];

                          return ListTile(
                            leading: const Icon(
                              Icons.playlist_play,
                              color: Color(0xFF39FF14),
                            ),
                            title: Text(
                              playlist.name,
                              style: const TextStyle(color: Colors.white),
                            ),
                            subtitle: Text(
                              '${playlist.songs.length} songs',
                              style: const TextStyle(color: Colors.white54),
                            ),
                            onTap: () async {
                              Navigator.pop(context);

                              try {
                                await PlaylistService.instance
                                    .addSongToPlaylist(
                                      playlistId: playlist.id,
                                      song: song,
                                    );

                                if (!mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${song.title} added to ${playlist.name}',
                                    ),
                                    backgroundColor: const Color(0xFF39FF14),
                                  ),
                                );
                              } catch (e) {
                                if (!mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      e.toString().replaceFirst(
                                        'Exception: ',
                                        '',
                                      ),
                                    ),
                                    backgroundColor: Colors.redAccent,
                                  ),
                                );
                              }
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();

    return Scaffold(
      backgroundColor: Colors.black,

      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text(
          'LOOLI — Search Test',
          style: TextStyle(
            color: Color(0xFF39FF14),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(onPressed: _signOut, icon: const Icon(Icons.logout)),
        ],
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),

            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,

                    style: const TextStyle(color: Colors.white),

                    textInputAction: TextInputAction.search,

                    onSubmitted: (_) => _searchSongs(),

                    decoration: InputDecoration(
                      hintText: 'Search any song...',

                      hintStyle: const TextStyle(color: Colors.white54),

                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),

                        borderSide: const BorderSide(color: Color(0xFF39FF14)),
                      ),

                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),

                        borderSide: const BorderSide(
                          color: Color(0xFF39FF14),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                IconButton(
                  onPressed: _isLoading ? null : _searchSongs,

                  icon: const Icon(
                    Icons.search,
                    color: Color(0xFF39FF14),
                    size: 30,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            icon: const Icon(Icons.library_music, color: Color(0xFF39FF14)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PlaylistsScreen()),
              );
            },
          ),

          Expanded(child: _buildBody(player)),

          const MiniPlayerBar(),
        ],
      ),
    );
  }

  Widget _buildBody(PlayerProvider player) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF39FF14)),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Text(
            _error!,
            textAlign: TextAlign.center,

            style: const TextStyle(color: Colors.redAccent),
          ),
        ),
      );
    }

    if (_songs.isEmpty) {
      return const Center(
        child: Text(
          'Search for a song',

          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    return ListView.builder(
      itemCount: _songs.length,

      itemBuilder: (context, index) {
        final song = _songs[index];

        final isCurrentSong = player.currentSong?.id == song.id;

        return ListTile(
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(8),

            child: Image.network(
              song.thumbnailUrl,

              width: 55,
              height: 55,

              fit: BoxFit.cover,

              errorBuilder: (_, __, ___) {
                return const SizedBox(
                  width: 55,
                  height: 55,

                  child: Icon(Icons.music_note, color: Color(0xFF39FF14)),
                );
              },
            ),
          ),

          title: Text(
            song.title,

            maxLines: 1,

            overflow: TextOverflow.ellipsis,

            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),

          subtitle: Text(
            song.artist,

            maxLines: 1,

            overflow: TextOverflow.ellipsis,

            style: const TextStyle(color: Colors.white54),
          ),

          trailing: SizedBox(
            width: 96,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (isCurrentSong && player.isLoading)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF39FF14),
                    ),
                  )
                else
                  IconButton(
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(8),
                    onPressed: () => _playSong(song),
                    icon: Icon(
                      isCurrentSong && player.isPlaying
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_outline,
                      color: const Color(0xFF39FF14),
                      size: 28,
                    ),
                  ),

                const SizedBox(width: 8),

                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(
                    Icons.more_vert,
                    color: Colors.white54,
                    size: 26,
                  ),
                  color: const Color(0xFF252525),
                  onSelected: (value) {
                    if (value == 'add_to_playlist') {
                      _showAddToPlaylistDialog(song);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem<String>(
                      value: 'add_to_playlist',
                      child: Row(
                        children: [
                          Icon(Icons.playlist_add, color: Color(0xFF39FF14)),
                          SizedBox(width: 12),
                          Text(
                            'Add to Playlist',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
