import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/data/mock_data_provider.dart';
import '../../core/models/app_user.dart';

/// Authentication repository contract for Mafqood.
abstract class AuthRepository {
  AppUser? get currentUser;
  Stream<AppUser?> get authStateChanges;

  Future<AppUser?> restoreSession();
  Future<AppUser> signInWithEmail(String email, String password);
  Future<AppUser> registerWithEmail({
    required String name,
    required String phone,
    required String email,
    required String password,
    String department = '',
  });
  Future<AppUser> signInWithGoogle();
  Future<void> switchUser(AppUser user);
  Future<void> signOut();
}

/// In-memory fake auth implementation for immediate UI & flow testing.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AppUser? initialUser})
      : _currentUser = initialUser ?? MockDataProvider.demoUsers.first;

  final _controller = StreamController<AppUser?>.broadcast();
  final List<AppUser> _users = List.of(MockDataProvider.demoUsers);
  AppUser? _currentUser;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Future<AppUser?> restoreSession() async => _currentUser;

  @override
  Stream<AppUser?> get authStateChanges async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<AppUser> signInWithEmail(String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final normalized = email.trim().toLowerCase();
    final existing = _users.where((u) => u.email.toLowerCase() == normalized);
    if (existing.isNotEmpty) {
      _currentUser = existing.first;
    } else {
      _currentUser = AppUser(
        uid: 'user_${DateTime.now().millisecondsSinceEpoch}',
        name: normalized.split('@').first,
        email: normalized,
        phone: '01000000000',
        role: normalized.contains('admin') ? 'admin' : 'user',
        createdAt: DateTime.now(),
      );
      _users.add(_currentUser!);
    }
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AppUser> registerWithEmail({
    required String name,
    required String phone,
    required String email,
    required String password,
    String department = '',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final user = AppUser(
      uid: 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
      department: department.trim(),
      role: 'user',
      createdAt: DateTime.now(),
    );
    _users.add(user);
    _currentUser = user;
    _controller.add(_currentUser);
    return user;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    _currentUser = MockDataProvider.demoUsers[1];
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> switchUser(AppUser user) async {
    _currentUser = user;
    _controller.add(_currentUser);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }
}

/// Production Firebase Auth + Firestore profile implementation.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    fb_auth.FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
  })  : _auth = auth ?? fb_auth.FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final fb_auth.FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;
  bool _googleInitialized = false;
  AppUser? _cachedUser;

  static const Set<String> _adminEmails = {
    'youssefmo7ahmefd76@gmail.com',
    'youssefmohamedelbasouny@gmail.com',
    'yousef@mafqood.app',
  };

  bool _isAdminEmail(String? email) =>
      email != null && _adminEmails.contains(email.trim().toLowerCase());

  @override
  AppUser? get currentUser => _cachedUser;

  @override
  Future<AppUser?> restoreSession() async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) {
      _cachedUser = null;
      return null;
    }
    try {
      final doc = await _firestore.collection('users').doc(fbUser.uid).get();
      if (doc.exists && doc.data() != null) {
        final loaded = AppUser.fromMap(doc.data()!, docId: doc.id);
        final shouldBeAdmin = loaded.isAdmin || _isAdminEmail(fbUser.email);
        _cachedUser = shouldBeAdmin && !loaded.isAdmin
            ? loaded.copyWith(role: 'admin')
            : loaded;
        if (shouldBeAdmin && !loaded.isAdmin) {
          await _firestore
              .collection('users')
              .doc(fbUser.uid)
              .set({'role': 'admin'}, SetOptions(merge: true));
        }
        return _cachedUser;
      }
    } catch (_) {
      // Fall back to FirebaseAuth metadata when offline or unreadable.
    }
    _cachedUser = AppUser(
      uid: fbUser.uid,
      name: (fbUser.displayName ?? '').trim().isNotEmpty
          ? fbUser.displayName!.trim()
          : (fbUser.email?.split('@').first ?? 'مستخدم'),
      email: fbUser.email ?? '',
      phone: fbUser.phoneNumber ?? '',
      role: _isAdminEmail(fbUser.email) ? 'admin' : 'user',
      createdAt: DateTime.now(),
    );
    return _cachedUser;
  }

  @override
  Stream<AppUser?> get authStateChanges {
    return _auth.authStateChanges().asyncMap((fbUser) async {
      if (fbUser == null) {
        _cachedUser = null;
        return null;
      }
      final doc = await _firestore.collection('users').doc(fbUser.uid).get();
      if (doc.exists && doc.data() != null) {
        final loaded = AppUser.fromMap(doc.data()!, docId: doc.id);
        final shouldBeAdmin = loaded.isAdmin || _isAdminEmail(fbUser.email);
        _cachedUser = shouldBeAdmin && !loaded.isAdmin
            ? loaded.copyWith(role: 'admin')
            : loaded;
      } else {
        _cachedUser = AppUser(
          uid: fbUser.uid,
          name: fbUser.displayName ?? 'مستخدم مفقود',
          email: fbUser.email ?? '',
          phone: fbUser.phoneNumber ?? '',
          role: _isAdminEmail(fbUser.email) ? 'admin' : 'user',
          createdAt: DateTime.now(),
        );
      }
      return _cachedUser;
    });
  }

  @override
  Future<AppUser> signInWithEmail(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = cred.user!.uid;
    final docRef = _firestore.collection('users').doc(uid);
    final doc = await docRef.get();
    final isAdmin = _isAdminEmail(email);
    if (doc.exists && doc.data() != null) {
      var user = AppUser.fromMap(doc.data()!, docId: uid);
      if (isAdmin && !user.isAdmin) {
        user = user.copyWith(role: 'admin');
        await docRef.update({'role': 'admin'});
      }
      _cachedUser = user;
    } else {
      final user = AppUser(
        uid: uid,
        name: cred.user?.displayName ?? email.split('@').first,
        email: email.trim(),
        phone: '',
        role: isAdmin ? 'admin' : 'user',
        createdAt: DateTime.now(),
      );
      await docRef.set(user.toMap());
      _cachedUser = user;
    }
    return _cachedUser!;
  }

  @override
  Future<AppUser> registerWithEmail({
    required String name,
    required String phone,
    required String email,
    required String password,
    String department = '',
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(name.trim());
    final user = AppUser(
      uid: cred.user!.uid,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      department: department.trim(),
      role: 'user',
      createdAt: DateTime.now(),
    );
    await _firestore.collection('users').doc(user.uid).set(user.toMap());
    _cachedUser = user;
    return user;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    if (!_googleInitialized) {
      await _googleSignIn.initialize(
        serverClientId:
            '409565324956-e4ha6be5akgnp8fi5sgfibcpnjos93ce.apps.googleusercontent.com',
      );
      _googleInitialized = true;
    }
    final googleAccount = await _googleSignIn.authenticate();
    final authTokens = googleAccount.authentication;
    final cred = fb_auth.GoogleAuthProvider.credential(
      idToken: authTokens.idToken,
    );
    final userCred = await _auth.signInWithCredential(cred);
    final fbUser = userCred.user!;
    final docRef = _firestore.collection('users').doc(fbUser.uid);
    final doc = await docRef.get();
    final isAdmin = _isAdminEmail(fbUser.email ?? googleAccount.email);
    if (doc.exists && doc.data() != null) {
      var user = AppUser.fromMap(doc.data()!, docId: fbUser.uid);
      if (isAdmin && !user.isAdmin) {
        user = user.copyWith(role: 'admin');
        await docRef.update({'role': 'admin'});
      }
      _cachedUser = user;
    } else {
      _cachedUser = AppUser(
        uid: fbUser.uid,
        name: fbUser.displayName ?? googleAccount.displayName ?? 'مستخدم مفقود',
        email: fbUser.email ?? googleAccount.email,
        phone: fbUser.phoneNumber ?? '',
        role: isAdmin ? 'admin' : 'user',
        avatarUrl: fbUser.photoURL,
        createdAt: DateTime.now(),
      );
      await docRef.set(_cachedUser!.toMap());
    }
    return _cachedUser!;
  }

  @override
  Future<void> switchUser(AppUser user) async {
    _cachedUser = user;
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _cachedUser = null;
  }
}
