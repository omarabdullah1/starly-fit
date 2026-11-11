import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../features/auth/data/models/app_user.dart';

/// Holds the signed-in profile and notifies the router on changes.
///
/// The profile stays live: [bind] subscribes to the user document so
/// permission / schedule edits made by managers reflect immediately.
class SessionStore extends ChangeNotifier {
  AppUser? _user;
  bool _ready = false;
  StreamSubscription<AppUser?>? _sub;

  AppUser? get user => _user;

  /// Non-null accessor for screens that are only reachable when signed in.
  AppUser get requireUser {
    final u = _user;
    if (u == null) throw StateError('No signed-in user');
    return u;
  }

  bool get isReady => _ready;
  bool get isLoggedIn => _user != null;

  void bind(AppUser user, Stream<AppUser?> updates) {
    _sub?.cancel();
    _user = user;
    _ready = true;
    notifyListeners();
    _sub = updates.listen((u) {
      if (u == null || u == _user) return;
      _user = u;
      notifyListeners();
    });
  }

  void markReady() {
    if (_ready) return;
    _ready = true;
    notifyListeners();
  }

  void clear() {
    _sub?.cancel();
    _sub = null;
    _user = null;
    _ready = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
