import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

final googleAuthProvider = Provider((ref) => GoogleAuthService());

class GoogleSelection {
  const GoogleSelection(this.uid, this.email, this.displayName, {this.flow});
  final String uid;
  final String email;
  final String? displayName;
  final GoogleAuthFlow? flow;
}

class GoogleAuthService {
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void>? _initialization;
  Future<void> _nativeQueue = Future.value();
  GoogleAuthFlow? _current;

  static Future<void> _initialize() => _initialization ??=
      Future<void>.sync(() => GoogleSignIn.instance.initialize())
          .catchError((Object error, StackTrace stackTrace) {
            _initialization = null;
            Error.throwWithStackTrace(error, stackTrace);
          });

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final result = _nativeQueue.then((_) => operation());
    _nativeQueue = result.then<void>((_) {}, onError: (_, _) {});
    return result;
  }

  GoogleAuthFlow begin() {
    _current?.close();
    return _current = GoogleAuthFlow._(this);
  }

  Future<void> clear() {
    _current = null;
    return _serialize(clearNativeSession);
  }

  Future<void> clearIfIdle() => _current == null ? clear() : Future.value();

  Future<GoogleSelection?> chooseAccount() async {
    await _initialize();
    final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw StateError('Google sign-in could not be completed.');
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final result = await FirebaseAuth.instance.signInWithCredential(credential);
    final user = result.user;
    if (user == null ||
        user.email == null ||
        user.email!.toLowerCase() != account.email.toLowerCase()) {
      throw StateError('Google sign-in could not be completed.');
    }
    return GoogleSelection(user.uid, user.email!, user.displayName);
  }

  Future<String> idToken(GoogleSelection selection) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null ||
        user.uid != selection.uid ||
        user.email != selection.email) {
      throw StateError('Choose your Google account again.');
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw StateError('Choose your Google account again.');
    }
    return token;
  }

  String? photoFor(String uid) {
    if (!isSupported) return null;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.uid != uid) return null;
      for (final info in user.providerData) {
        if (info.providerId != 'google.com') continue;
        final url = Uri.tryParse(info.photoURL ?? '');
        if (url != null &&
            url.isScheme('https') &&
            url.host.endsWith('.googleusercontent.com')) {
          return url.toString();
        }
      }
    } catch (_) {
      // The Safra session can still be used when Firebase is unavailable.
    }
    return null;
  }

  @visibleForTesting
  Future<void> clearNativeSession() async {
    if (!isSupported) return;
    try {
      if (FirebaseAuth.instance.currentUser != null) {
        await FirebaseAuth.instance.signOut();
      }
    } catch (_) {
      // The Safra session is cleared separately.
    }
    try {
      await _initialize();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Google sign-out must not block Safra sign-out.
    }
  }
}

class GoogleAuthFlow {
  GoogleAuthFlow._(this._service);

  final GoogleAuthService _service;

  bool get isCurrent => identical(_service._current, this);

  Future<GoogleSelection?> chooseAccount() => _service._serialize(() async {
    if (!isCurrent) return null;
    final selection = await _service.chooseAccount();
    if (!isCurrent || selection == null) return null;
    return GoogleSelection(
      selection.uid,
      selection.email,
      selection.displayName,
      flow: this,
    );
  });

  void keepSession() {
    if (isCurrent) _service._current = null;
  }

  void close() {
    if (isCurrent) _service.clear();
  }
}
