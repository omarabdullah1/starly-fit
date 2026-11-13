import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Creates / updates Firebase Auth accounts for OTHER people (crew members,
/// member PIN logins) without signing out the current user.
///
/// It uses a second [FirebaseApp] instance with its own auth session, so the
/// primary session of the trainer / manager stays intact.
///
/// NOTE: for production hardening you can move this into a Cloud Function
/// using the Admin SDK (requires the Blaze plan). The repository contracts
/// stay the same.
class SecondaryAuth {
  static const _appName = 'starly-fit-secondary';

  FirebaseApp? _app;

  Future<FirebaseAuth> _auth() async {
    if (_app == null) {
      final existing = Firebase.apps.where((a) => a.name == _appName);
      _app = existing.isNotEmpty
          ? existing.first
          : await Firebase.initializeApp(name: _appName, options: Firebase.app().options);
    }
    return FirebaseAuth.instanceFor(app: _app!);
  }

  /// Creates an email/password account and returns its uid.
  Future<String> createAccount({required String email, required String password}) async {
    final auth = await _auth();
    try {
      final cred = await auth.createUserWithEmailAndPassword(email: email, password: password);
      return cred.user!.uid;
    } finally {
      await auth.signOut();
    }
  }

  /// Rotates the password of an account whose current password is known
  /// (used to regenerate a member PIN).
  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    final auth = await _auth();
    try {
      final cred = await auth.signInWithEmailAndPassword(email: email, password: currentPassword);
      await cred.user!.updatePassword(newPassword);
    } finally {
      await auth.signOut();
    }
  }
}
