import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../i18n.dart';
import 'auth_config.dart';

/// The signed-in user, reduced to what the app needs. Keeping this
/// separate from Firebase's [User] lets widget tests inject a fake
/// auth service without any Firebase plugin.
class AuthUser {
  const AuthUser({required this.uid, required this.email, this.displayName});

  final String uid;
  final String email;
  final String? displayName;
}

/// Auth failure with a Bengali message safe to show the user.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Authentication boundary (2026-12-12 auth round). The app shows
/// no data before sign-in: Google or email/password. Facebook is
/// deliberately not offered (needs a Facebook app + review).
abstract class AuthService {
  /// Emits the current user, or null when signed out.
  Stream<AuthUser?> get authState;
  AuthUser? get currentUser;

  Future<void> signInWithGoogle();
  Future<void> signInWithEmail(String email, String password);
  Future<void> signUpWithEmail(String name, String email, String password);
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

/// Firebase Auth implementation. Assumes Firebase core is already
/// initialised (SyncService.init in main). Web Google sign-in uses
/// the Firebase popup flow; Android uses google_sign_in to obtain
/// an ID token for [GoogleAuthProvider.credential] — that path
/// needs [googleServerClientId] filled in (see auth_config.dart).
class FirebaseAuthService implements AuthService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  bool _googleInitialized = false;

  AuthUser? _map(User? user) => user == null
      ? null
      : AuthUser(
          uid: user.uid,
          email: user.email ?? '',
          displayName: user.displayName,
        );

  @override
  Stream<AuthUser?> get authState => _auth.authStateChanges().map(_map);

  @override
  AuthUser? get currentUser => _map(_auth.currentUser);

  @override
  Future<void> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        await _auth.signInWithPopup(GoogleAuthProvider());
        return;
      }
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId: googleServerClientIdConfigured
              ? googleServerClientId
              : null,
        );
        _googleInitialized = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw AuthException(t('Google sign-in did not complete', 'Google সাইন-ইন সম্পূর্ণ হয়নি'));
      }
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFor(e.code));
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw AuthException(t('Sign-in was cancelled', 'সাইন-ইন বাতিল করা হয়েছে'));
      }
      throw AuthException(t('Google sign-in failed — please try again', 'Google সাইন-ইন করা যায়নি — আবার চেষ্টা করুন'));
    }
  }

  @override
  Future<void> signInWithEmail(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFor(e.code));
    }
  }

  @override
  Future<void> signUpWithEmail(
    String name,
    String email,
    String password,
  ) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (name.trim().isNotEmpty) {
        await cred.user?.updateDisplayName(name.trim());
      }
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFor(e.code));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(_messageFor(e.code));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      if (!kIsWeb) await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Google session may not exist (email sign-in) — fine.
    }
    await _auth.signOut();
  }

  String _messageFor(String code) => switch (code) {
    'invalid-email' => t('That email address is not valid', 'ইমেইল ঠিকানাটি সঠিক নয়'),
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' => t('Email or password is incorrect', 'ইমেইল বা পাসওয়ার্ড ভুল'),
    'email-already-in-use' => t(
      'An account already exists for this email — sign in instead',
      'এই ইমেইলে আগেই অ্যাকাউন্ট আছে — সাইন ইন করুন',
    ),
    'weak-password' => t(
      'Use a stronger password (at least 6 characters)',
      'পাসওয়ার্ড আরও শক্ত করুন (কমপক্ষে ৬ অক্ষর)',
    ),
    'user-disabled' => t('This account has been disabled', 'এই অ্যাকাউন্টটি বন্ধ করা হয়েছে'),
    'too-many-requests' => t(
      'Too many attempts — please wait a while and try again',
      'অনেকবার চেষ্টা হয়েছে — কিছুক্ষণ পরে আবার চেষ্টা করুন',
    ),
    'network-request-failed' => t('No internet connection', 'ইন্টারনেট সংযোগ নেই'),
    'popup-closed-by-user' => t('Sign-in was cancelled', 'সাইন-ইন বাতিল করা হয়েছে'),
    _ => t('Sign-in failed — please try again', 'সাইন-ইন করা যায়নি — আবার চেষ্টা করুন'),
  };
}
