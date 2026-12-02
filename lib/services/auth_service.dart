import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config/app_config.dart';

/// Пайдаланушы профилі (Firestore: users/{uid}).
class AppUser {
  const AppUser({required this.uid, required this.email, required this.name, required this.role});

  final String uid;
  final String email;
  final String name;
  final String role; // viewer | editor | admin

  bool get isAdmin => role == 'admin';
  bool get isEditor => role == 'editor' || role == 'admin';

  factory AppUser.fromDoc(String uid, Map<String, dynamic>? d, User? fallback) => AppUser(
    uid: uid,
    email: (d?['email'] as String?) ?? fallback?.email ?? '',
    name: (d?['name'] as String?) ?? fallback?.displayName ?? (fallback?.email?.split('@').first ?? ''),
    role: const ['viewer', 'editor', 'admin'].contains(d?['role']) ? d!['role'] as String : 'viewer',
  );
}

/// Кіру нәтижесі: сәтті болса — null, әйтпесе қате коды.
typedef AuthResult = String?;

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  Stream<User?> get authChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) => _db.collection('users').doc(uid);

  /// Пайдаланушы профилі — рөл өзгерсе, бірден жаңарады.
  Stream<AppUser> profile(User user) =>
      _userDoc(user.uid).snapshots().map((s) => AppUser.fromDoc(user.uid, s.data(), user));

  Future<AuthResult> signIn(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      await _ensureProfile(cred.user);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (_) {
      return 'unknown';
    }
  }

  Future<AuthResult> signUp(String name, String email, String password) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      final user = cred.user;
      if (user == null) return 'unknown';
      await user.updateDisplayName(name.trim());
      await _userDoc(
        user.uid,
      ).set({'name': name.trim(), 'email': email.trim(), 'role': 'viewer', 'createdAt': FieldValue.serverTimestamp()});
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (_) {
      return 'unknown';
    }
  }

  // ---------------- Google ----------------
  Future<void>? _googleInit;

  Future<void> _initGoogle() => _googleInit ??= GoogleSignIn.instance.initialize(
    clientId: defaultTargetPlatform == TargetPlatform.iOS ? AppConfig.googleIosClientId : null,
    serverClientId: AppConfig.googleWebClientId,
  );

  /// Google арқылы кіру / тіркелу. Бас тартса — 'canceled'.
  Future<AuthResult> signInWithGoogle() async {
    if (kIsWeb) return _signInWithGoogleWeb();
    try {
      await _initGoogle();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) return 'unknown';
      final cred = await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
      await _ensureProfile(cred.user, fallbackName: account.displayName);
      return null;
    } on GoogleSignInException catch (e) {
      return e.code == GoogleSignInExceptionCode.canceled ? 'canceled' : 'google-failed';
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (_) {
      return 'unknown';
    }
  }

  /// Веб (PWA): Google терезесі. Popup ашылмаса (iPhone-дағы үй экранынан ашылған режим) — redirect.
  Future<AuthResult> _signInWithGoogleWeb() async {
    final provider = GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'});
    try {
      final cred = await _auth.signInWithPopup(provider);
      await _ensureProfile(cred.user);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' || e.code == 'cancelled-popup-request') return 'canceled';
      if (e.code == 'popup-blocked' || e.code == 'operation-not-supported-in-this-environment') {
        try {
          await _auth.signInWithRedirect(provider);
          return 'canceled'; // бет қайта жүктеледі; нәтижені completeWebRedirect() алады
        } on FirebaseAuthException catch (e2) {
          return e2.code;
        }
      }
      return e.code;
    } catch (_) {
      return 'unknown';
    }
  }

  /// Вебте redirect арқылы кіргеннен кейін профильді жасау. main()-де шақырылады.
  Future<void> completeWebRedirect() async {
    if (!kIsWeb) return;
    try {
      final cred = await _auth.getRedirectResult();
      await _ensureProfile(cred.user);
    } catch (_) {}
  }

  Future<AuthResult> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (_) {
      return 'unknown';
    }
  }

  /// Ескі аккаунттарда профиль құжаты болмауы мүмкін — жасап қоямыз.
  Future<void> _ensureProfile(User? user, {String? fallbackName}) async {
    if (user == null) return;
    try {
      final doc = await _userDoc(user.uid).get();
      if (!doc.exists) {
        final name = (user.displayName?.trim().isNotEmpty ?? false)
            ? user.displayName!.trim()
            : (fallbackName?.trim().isNotEmpty ?? false)
            ? fallbackName!.trim()
            : (user.email?.split('@').first ?? '');
        await _userDoc(
          user.uid,
        ).set({'name': name, 'email': user.email ?? '', 'role': 'viewer', 'createdAt': FieldValue.serverTimestamp()});
      }
    } catch (_) {
      // Профиль кейін жасалады; кіруге кедергі емес
    }
  }

  Future<void> signOut() async {
    try {
      if (_googleInit != null && !kIsWeb) await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _auth.signOut();
  }
}
