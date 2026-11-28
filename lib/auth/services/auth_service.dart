import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode, debugPrint;
import 'package:google_sign_in/google_sign_in.dart';

import '../../data/format.dart';

class AuthService {
  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  static const _webClientId =
      '514949730324-4uhqj41htdcij01k6s435bbevs7ancsk.apps.googleusercontent.com';
  static bool _googleReady = false;

  static User? get user => _auth.currentUser;
  static Stream<User?> get changes => _auth.authStateChanges();

  static String get name => user?.displayName?.trim().isNotEmpty == true
      ? user!.displayName!
      : (user?.email?.split('@').first ?? 'User');
  static String get avatar {
    // Studio-la upload panna photo irundha adhu, illana letter avatar
    final p = user?.photoURL ?? '';
    return p.contains('res.cloudinary.com') ? p : avatarFor(name);
  }

  // ---------- Email / password ----------
  static Future<void> signIn(String email, String pass) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: pass,
    );
    await _ensureProfile(cred.user!);
  }

  static Future<void> register(String name, String email, String pass) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: pass,
    );
    await cred.user!.updateDisplayName(name.trim());
    await _db.collection('users').doc(cred.user!.uid).set({
      'name': name.trim(),
      'email': email.trim(),
      'avatar': avatarFor(name.trim()),
      'subscribers': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------- Google ----------
  static Future<void> _ensureGoogleInit() async {
    if (_googleReady) return;
    await GoogleSignIn.instance.initialize(serverClientId: _webClientId);
    _googleReady = true;
  }

  /// Returns null when the user closes the chooser without picking an account.
  static Future<User?> signInWithGoogle() async {
    UserCredential cred;

    if (kIsWeb) {
      // Popup must start directly from the tap: nothing is awaited before it.
      final provider = GoogleAuthProvider()
        ..setCustomParameters({'prompt': 'select_account'});
      try {
        debugPrint('[G] popup start');
        cred = await _auth.signInWithPopup(provider);
        debugPrint('[G] popup done uid=${cred.user?.uid}');
      } on FirebaseAuthException catch (e) {
        debugPrint('[G] popup error code=${e.code} msg=${e.message}');
        if (e.code == 'popup-closed-by-user' ||
            e.code == 'cancelled-popup-request') {
          return null;
        }
        rethrow;
      }
    } else {
      await _ensureGoogleInit();
      try {
        debugPrint('[G] authenticate start');
        final account = await GoogleSignIn.instance.authenticate();
        final idToken = account.authentication.idToken;
        debugPrint('[G] authenticate done idToken=${idToken != null}');
        if (idToken == null) {
          throw FirebaseAuthException(
            code: 'missing-id-token',
            message: 'Google did not return an ID token.',
          );
        }
        cred = await _auth.signInWithCredential(
          GoogleAuthProvider.credential(idToken: idToken),
        );
        debugPrint('[G] firebase signIn done uid=${cred.user?.uid}');
      } on GoogleSignInException catch (e) {
        debugPrint('[G] google error code=${e.code} desc=${e.description}');
        if (e.code == GoogleSignInExceptionCode.canceled) return null;
        rethrow;
      }
    }

    final u = cred.user;
    if (u != null) {
      try {
        await _ensureProfile(u); // creates users/{uid} on the first login
      } catch (e) {
        // Profile fail aanalum sign-in continue aagum
        debugPrint('[G] ensureProfile failed: $e');
      }
    }
    return u;
  }

  // ---------- Profile ----------
  static Future<void> _ensureProfile(User u) async {
    final ref = _db.collection('users').doc(u.uid);
    final snap = await ref.get();
    if (!snap.exists) {
      final n = u.displayName ?? u.email?.split('@').first ?? 'User';
      await ref.set({
        'name': n,
        'email': u.email,
        'avatar': avatarFor(n),
        'subscribers': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  static Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  // ---------- Sign out ----------
  static Future<void> signOut() async {
    if (!kIsWeb) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }

  // ---------- Error messages ----------
  static String _authMessage(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'The email or password you entered is incorrect.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Your password is too weak. Please use at least 6 characters.';
      case 'operation-not-allowed':
        return 'Google sign-in is not enabled in Firebase Authentication.';
      case 'network-request-failed':
        return 'Unable to connect. Please check your internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'requires-recent-login':
        return 'For security reasons, please sign in again to continue.';
      case 'account-exists-with-different-credential':
        return 'This email is already registered with a different sign-in method.';
      case 'popup-blocked':
        return 'Your browser blocked the sign-in window. Please allow pop-ups and try again.';
      case 'unauthorized-domain':
        return 'This domain is not authorized. Add it in Firebase Authentication > Settings > Authorized domains.';
      case 'missing-id-token':
        return 'Google sign-in could not be completed. Please try again.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  static String friendly(Object e) {
    if (e is FirebaseAuthException) {
      final msg = _authMessage(e.code);
      // Debug mode-la real error code-um kaattum
      return kDebugMode ? '$msg [${e.code}]' : msg;
    }

    if (e is GoogleSignInException) {
      switch (e.code) {
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          return 'Google sign-in is not configured correctly. Please contact support.';
        case GoogleSignInExceptionCode.uiUnavailable:
          return 'Google sign-in is unavailable right now. Please try again.';
        case GoogleSignInExceptionCode.interrupted:
          return 'Sign-in was interrupted. Please try again.';
        default:
          return 'Google sign-in failed. Please try again.';
      }
    }

    if (e is UnimplementedError || e is UnsupportedError) {
      return 'Google sign-in is not supported on this platform.';
    }

    return kDebugMode
        ? 'Error: $e'
        : 'Something went wrong. Please try again.';
  }
}