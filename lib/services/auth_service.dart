
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// All Firebase logic lives here, so screens only call simple methods.
class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  /// Waits for Firebase to restore the saved session.
  Future<bool> isLoggedIn() async =>
      (await _auth.authStateChanges().first) != null;

  /// Sign in existing user.
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  /// Send password reset email.
  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  /// Create account and save initial profile in Firestore.
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = cred.user!;

    try {
      await _db.collection('users').doc(user.uid).set({
        'name': name,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      await user.delete();
      rethrow;
    }
  }

  /// Fetch user's name.
  Future<String?> fetchName() async {
    final user = _auth.currentUser;

    if (user == null) {
      return null;
    }

    try {
      final doc = await _db.collection('users').doc(user.uid).get();
      return doc.data()?['name'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Fetch complete user profile.
  Future<Map<String, dynamic>> fetchProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    final doc = await _db.collection('users').doc(user.uid).get();

    return doc.data() ?? {};
  }

  /// Update user profile.
  Future<void> updateProfile({
    required String name,
    required String phone,
    required String city,
    required String address,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    await _db.collection('users').doc(user.uid).set({
      'name': name,
      'phone': phone,
      'city': city,
      'address': address,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Sign out user.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Convert Firebase errors into readable messages.
  static String message(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          return 'Incorrect email or password.';

        case 'invalid-email':
          return 'Enter a valid email address.';

        case 'email-already-in-use':
          return 'This email is already in use. Try logging in.';

        case 'weak-password':
          return 'Password must be at least 6 characters.';

        case 'user-disabled':
          return 'This account has been disabled.';

        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';

        case 'network-request-failed':
          return 'No internet connection. Check your network.';

        default:
          return e.message ?? 'Authentication failed.';
      }
    }

    if (e is FirebaseException && e.code == 'permission-denied') {
      return 'Permission denied. Check your Firestore rules.';
    }

    return 'Something went wrong. Please try again.';
  }
}
