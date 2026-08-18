import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'fcm_service.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Current logged-in user (null if not signed in).
  User? get currentUser => _auth.currentUser;

  /// Stream of auth state changes.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ─── Email / Password ──────────────────────────────────────────────────────

  /// Register a new user with email, password, and name.
  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    // Update display name
    await cred.user?.updateDisplayName(name);
    // Save user profile to Firestore
    await _saveUserProfile(cred.user!, displayName: name);
    return cred;
  }

  /// Sign in with email and password.
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _saveUserProfile(cred.user!);
    return cred;
  }

  // ─── Google Sign In ────────────────────────────────────────────────────────

  /// Sign in with Google. Returns the UserCredential on success.
  Future<UserCredential?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // Web flow using Firebase Auth popup
        final provider = GoogleAuthProvider();
        final cred = await _auth.signInWithPopup(provider);
        await _saveUserProfile(cred.user!);
        return cred;
      } else {
        // Mobile flow
        final googleSignIn = GoogleSignIn();
        final googleUser = await googleSignIn.signIn();
        if (googleUser == null) return null; // user cancelled

        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        final cred = await _auth.signInWithCredential(credential);
        await _saveUserProfile(cred.user!);
        return cred;
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('[AuthService] FirebaseAuthException during Google sign in: ${e.code} - ${e.message}');
      if (e.code == 'configuration-not-found') {
        throw 'Google Sign-In is not enabled in Firebase Console. Please enable Google provider under Authentication -> Sign-in method.';
      }
      rethrow;
    } catch (e) {
      debugPrint('[AuthService] Google sign in error: $e');
      rethrow;
    }
  }

  // ─── Sign Out ──────────────────────────────────────────────────────────────

  Future<void> signOut() async {
    if (!kIsWeb) {
      try {
        await GoogleSignIn().signOut();
      } catch (e) {
        debugPrint('[AuthService] Error signing out of GoogleSignIn: $e');
      }
    }
    await _auth.signOut();
  }

  // ─── User Profile ──────────────────────────────────────────────────────────

  /// Saves / updates the user profile in Firestore and updates FCM token.
  Future<void> _saveUserProfile(User user, {String? displayName}) async {
    try {
      // Get latest FCM token
      String? fcmToken;
      try {
        fcmToken = await FirebaseMessaging.instance.getToken();
      } catch (_) {}

      final data = <String, dynamic>{
        'uid': user.uid,
        'email': user.email ?? '',
        'name': displayName ?? user.displayName ?? user.email?.split('@').first ?? 'User',
        'photoUrl': user.photoURL ?? '',
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (fcmToken != null && fcmToken.isNotEmpty) {
        data['fcmToken'] = fcmToken;
      }

      await _db
          .collection('users')
          .doc(user.uid)
          .set(data, SetOptions(merge: true));

      // Trigger FcmService token update
      await FcmService.instance.saveTokenToFirestore();
    } catch (e) {
      debugPrint('[AuthService] Non-fatal error saving user profile: $e');
    }
  }

  /// Update the stored FCM token for the current user.
  Future<void> updateFcmToken(String token) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).update({'fcmToken': token});
  }

  /// Fetch user profile from Firestore.
  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    return doc.data();
  }
}
