import 'package:cloud_firestore/cloud_firestore.dart';

import 'song.dart';

class Playlist {
  final String id;
  final String name;
  final List<Song> songs;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Playlist({
    required this.id,
    required this.name,
    this.songs = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory Playlist.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    final rawSongs = List<dynamic>.from(data['songs'] as List<dynamic>? ?? []);

    return Playlist(
      id: doc.id,
      name: data['name'] as String? ?? '',
      songs: rawSongs
          .map((song) => Song.fromMap(Map<String, dynamic>.from(song as Map)))
          .toList(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}
