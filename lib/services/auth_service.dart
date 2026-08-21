import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:looli/services/firestore_service.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  bool _initialized = false;

  Future<void> _initializeGoogleSignIn() async {
    if (_initialized) {
      return;
    }

    await _googleSignIn.initialize();
    _initialized = true;
  }

  Future<UserCredential?> signInWithGoogle() async {
    await _initializeGoogleSignIn();

    try {
      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();

      final GoogleSignInAuthentication googleAuth = googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);

      final user = userCredential.user;

      if (user != null) {
        await FirestoreService.instance.createOrUpdateUser(user);
      }

      return userCredential;
    } on GoogleSignInException {
      rethrow;
    } on FirebaseAuthException {
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();

    if (_initialized) {
      await _googleSignIn.signOut();
    }
  }

  User? get currentUser => _auth.currentUser;
}
