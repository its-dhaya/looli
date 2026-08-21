import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/playlist.dart';
import '../models/song.dart';

class PlaylistService {
  PlaylistService._();

  static final PlaylistService instance = PlaylistService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // =========================
  // CURRENT USER
  // =========================

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    return user.uid;
  }

  // =========================
  // PLAYLIST COLLECTION
  // =========================

  CollectionReference<Map<String, dynamic>> get _playlistsRef {
    return _firestore.collection('users').doc(_userId).collection('playlists');
  }

  // =========================
  // CREATE PLAYLIST
  // =========================

  Future<String> createPlaylist(String name) async {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      throw Exception('Playlist name cannot be empty');
    }

    final docRef = await _playlistsRef.add({
      'name': trimmedName,
      'songs': [],
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }

  // =========================
  // GET USER PLAYLISTS
  // =========================

  Stream<List<Playlist>> getPlaylists() {
    return _playlistsRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) => Playlist.fromFirestore(doc)).toList(),
        );
  }

  // =========================
  // ADD SONG TO PLAYLIST
  // =========================

  Future<void> addSongToPlaylist({
    required String playlistId,
    required Song song,
  }) async {
    final playlistRef = _playlistsRef.doc(playlistId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(playlistRef);

      if (!snapshot.exists) {
        throw Exception('Playlist not found');
      }

      final data = snapshot.data() ?? {};

      final rawSongs = List<dynamic>.from(
        data['songs'] as List<dynamic>? ?? [],
      );

      // Prevent duplicate songs in the same playlist.
      final alreadyExists = rawSongs.any((item) {
        final songData = Map<String, dynamic>.from(item as Map);

        return songData['id'] == song.id;
      });

      if (alreadyExists) {
        throw Exception('This song is already in the playlist');
      }

      rawSongs.add(song.toMap());

      transaction.update(playlistRef, {
        'songs': rawSongs,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // =========================
  // REMOVE SONG FROM PLAYLIST
  // =========================

  Future<void> removeSongFromPlaylist({
    required String playlistId,
    required String songId,
  }) async {
    final playlistRef = _playlistsRef.doc(playlistId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(playlistRef);

      if (!snapshot.exists) {
        throw Exception('Playlist not found');
      }

      final data = snapshot.data() ?? {};

      final rawSongs = List<dynamic>.from(
        data['songs'] as List<dynamic>? ?? [],
      );

      rawSongs.removeWhere((item) {
        final songData = Map<String, dynamic>.from(item as Map);

        return songData['id'] == songId;
      });

      transaction.update(playlistRef, {
        'songs': rawSongs,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // =========================
  // RENAME PLAYLIST
  // =========================

  Future<void> renamePlaylist({
    required String playlistId,
    required String newName,
  }) async {
    final trimmedName = newName.trim();

    if (trimmedName.isEmpty) {
      throw Exception('Playlist name cannot be empty');
    }

    await _playlistsRef.doc(playlistId).update({
      'name': trimmedName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // =========================
  // DELETE PLAYLIST
  // =========================

  Future<void> deletePlaylist(String playlistId) async {
    await _playlistsRef.doc(playlistId).delete();
  }
}
