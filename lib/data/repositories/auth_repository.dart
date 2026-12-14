import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/data/mock_data_provider.dart';
import '../../core/models/app_user.dart';

/// User-facing authentication error with clear Arabic feedback.
class AuthFriendlyException implements Exception {
  const AuthFriendlyException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Authentication repository contract for Mafqood.
abstract class AuthRepository {
  AppUser? get currentUser;
  Stream<AppUser?> get authStateChanges;

  void hydrateSync([AppUser? fallback]);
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
  Future<void> sendPasswordResetEmail(String email);
  Future<AppUser> updateProfileAvatar(String avatarUrl);
  Future<AppUser> updateProfileData({
    required String name,
    required String phone,
    required String department,
  });
  Future<void> setPresence({required bool isOnline});
  Future<void> switchUser(AppUser user);
  Future<void> signOut();
}

/// In-memory fake auth implementation for immediate UI & offline flow testing.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AppUser? initialUser}) : _currentUser = initialUser;

  final _controller = StreamController<AppUser?>.broadcast();
  final List<AppUser> _users = List.of(MockDataProvider.demoUsers);
  AppUser? _currentUser;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  void hydrateSync([AppUser? fallback]) {
    _currentUser ??= fallback;
  }

  @override
  Future<AppUser?> restoreSession() async => _currentUser;

  @override
  Stream<AppUser?> get authStateChanges async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<AppUser> signInWithEmail(String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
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
    await Future<void>.delayed(const Duration(milliseconds: 250));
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
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _currentUser = MockDataProvider.demoUsers[1];
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }

  @override
  Future<AppUser> updateProfileAvatar(String avatarUrl) async {
    if (_currentUser == null) {
      throw const AuthFriendlyException('يرجى تسجيل الدخول أولاً');
    }
    _currentUser = _currentUser!.copyWith(avatarUrl: avatarUrl);
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AppUser> updateProfileData({
    required String name,
    required String phone,
    required String department,
  }) async {
    if (_currentUser == null) {
      throw const AuthFriendlyException('يرجى تسجيل الدخول أولاً');
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _currentUser = _currentUser!.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      department: department.trim(),
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> setPresence({required bool isOnline}) async {
    if (_currentUser == null) return;
    _currentUser = _currentUser!.copyWith(
      isOnline: isOnline,
      lastSeen: DateTime.now(),
    );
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

  static const String _webServerClientId =
      '409565324956-e4ha6be5akgnp8fi5sgfibcpnjos93ce.apps.googleusercontent.com';

  static const Set<String> _adminEmails = {
    'youssefmo7ahmefd76@gmail.com',
    'youssefmohamedelbasouny@gmail.com',
    'yousef@mafqood.app',
  };

  bool _isAdminEmail(String? email) =>
      email != null && _adminEmails.contains(email.trim().toLowerCase());

  String _resolveDisplayName(String? rawName, String? email, [String? alt]) {
    for (final candidate in [rawName, alt]) {
      final clean = (candidate ?? '').trim();
      if (clean.isNotEmpty && clean != 'مستخدم مفقود') {
        return clean;
      }
    }
    final cleanEmail = (email ?? '').trim();
    if (cleanEmail.contains('@')) {
      final prefix = cleanEmail.split('@').first.trim();
      if (prefix.isNotEmpty) return prefix;
    }
    return 'طالب السلاب';
  }

  @override
  AppUser? get currentUser => _cachedUser;

  @override
  void hydrateSync([AppUser? fallback]) {
    final fbUser = _auth.currentUser;
    if (fbUser == null) {
      _cachedUser = null;
      return;
    }
    if (fallback != null && fallback.uid == fbUser.uid) {
      final resolvedName =
      _resolveDisplayName(fallback.name, fbUser.email, fbUser.displayName);
      final isAdmin = fallback.isAdmin || _isAdminEmail(fbUser.email);
      _cachedUser = fallback.copyWith(
        name: resolvedName,
        role: isAdmin ? 'admin' : fallback.role,
      );
      return;
    }
    _cachedUser = AppUser(
      uid: fbUser.uid,
      name: _resolveDisplayName(fbUser.displayName, fbUser.email),
      email: fbUser.email ?? '',
      phone: fbUser.phoneNumber ?? '',
      role: _isAdminEmail(fbUser.email) ? 'admin' : 'user',
      avatarUrl: fbUser.photoURL,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<AppUser?> restoreSession() async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) {
      _cachedUser = null;
      return null;
    }
    try {
      final doc = await _firestore
          .collection('users')
          .doc(fbUser.uid)
          .get()
          .timeout(const Duration(seconds: 4));
      if (doc.exists && doc.data() != null) {
        final loaded = AppUser.fromMap(doc.data()!, docId: doc.id);
        final resolvedName = _resolveDisplayName(
          loaded.name,
          fbUser.email,
          fbUser.displayName,
        );
        final shouldBeAdmin = loaded.isAdmin || _isAdminEmail(fbUser.email);
        final needsHeal =
            resolvedName != loaded.name || (shouldBeAdmin && !loaded.isAdmin);
        _cachedUser = loaded.copyWith(
          name: resolvedName,
          role: shouldBeAdmin ? 'admin' : loaded.role,
        );
        if (needsHeal) {
          unawaited(
            _firestore.collection('users').doc(fbUser.uid).set(
              {
                'name': resolvedName,
                if (shouldBeAdmin) 'role': 'admin',
              },
              SetOptions(merge: true),
            ),
          );
        }
        return _cachedUser;
      }
    } catch (_) {
      // Keep local/FirebaseAuth session if Firestore is unreachable.
    }
    hydrateSync(_cachedUser);
    return _cachedUser;
  }

  @override
  Stream<AppUser?> get authStateChanges {
    return _auth.authStateChanges().asyncMap((fbUser) async {
      if (fbUser == null) {
        _cachedUser = null;
        return null;
      }
      try {
        final doc = await _firestore
            .collection('users')
            .doc(fbUser.uid)
            .get()
            .timeout(const Duration(seconds: 4));
        if (doc.exists && doc.data() != null) {
          final loaded = AppUser.fromMap(doc.data()!, docId: doc.id);
          final shouldBeAdmin = loaded.isAdmin || _isAdminEmail(fbUser.email);
          _cachedUser = loaded.copyWith(
            name: _resolveDisplayName(
              loaded.name,
              fbUser.email,
              fbUser.displayName,
            ),
            role: shouldBeAdmin ? 'admin' : loaded.role,
          );
          return _cachedUser;
        }
      } catch (_) {}

      _cachedUser = AppUser(
        uid: fbUser.uid,
        name: _resolveDisplayName(fbUser.displayName, fbUser.email),
        email: fbUser.email ?? '',
        phone: fbUser.phoneNumber ?? '',
        role: _isAdminEmail(fbUser.email) ? 'admin' : 'user',
        avatarUrl: fbUser.photoURL,
        createdAt: DateTime.now(),
      );
      return _cachedUser;
    });
  }

  @override
  Future<AppUser> signInWithEmail(String email, String password) async {
    final cleanEmail = email.trim();
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final fbUser = cred.user!;
      final isAdmin = _isAdminEmail(cleanEmail);

      AppUser resolvedUser = AppUser(
        uid: fbUser.uid,
        name: _resolveDisplayName(fbUser.displayName, fbUser.email ?? cleanEmail),
        email: fbUser.email ?? cleanEmail,
        phone: fbUser.phoneNumber ?? '',
        role: isAdmin ? 'admin' : 'user',
        avatarUrl: fbUser.photoURL,
        createdAt: DateTime.now(),
      );

      try {
        final docRef = _firestore.collection('users').doc(fbUser.uid);
        final doc = await docRef.get().timeout(const Duration(seconds: 4));
        if (doc.exists && doc.data() != null) {
          var loaded = AppUser.fromMap(doc.data()!, docId: fbUser.uid);
          final fixedName = _resolveDisplayName(
            loaded.name,
            fbUser.email ?? cleanEmail,
            fbUser.displayName,
          );
          final updates = <String, dynamic>{};
          if (isAdmin && !loaded.isAdmin) {
            loaded = loaded.copyWith(role: 'admin');
            updates['role'] = 'admin';
          }
          if (fixedName != loaded.name) {
            loaded = loaded.copyWith(name: fixedName);
            updates['name'] = fixedName;
          }
          if (updates.isNotEmpty) {
            unawaited(docRef.set(updates, SetOptions(merge: true)));
          }
          resolvedUser = loaded;
        } else {
          unawaited(docRef.set(resolvedUser.toMap(), SetOptions(merge: true)));
        }
      } catch (_) {
        // Proceed smoothly even if Firestore profile sync lags.
      }

      _cachedUser = resolvedUser;
      return resolvedUser;
    } on fb_auth.FirebaseAuthException catch (e) {
      throw AuthFriendlyException(_mapFirebaseAuthError(e));
    }
  }

  @override
  Future<AppUser> registerWithEmail({
    required String name,
    required String phone,
    required String email,
    required String password,
    String department = '',
  }) async {
    final cleanEmail = email.trim();
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final cleanName = _resolveDisplayName(name, cleanEmail);
      await cred.user?.updateDisplayName(cleanName);
      final user = AppUser(
        uid: cred.user!.uid,
        name: cleanName,
        email: cleanEmail,
        phone: phone.trim(),
        department: department.trim(),
        role: _isAdminEmail(cleanEmail) ? 'admin' : 'user',
        createdAt: DateTime.now(),
      );
      try {
        await _firestore
            .collection('users')
            .doc(user.uid)
            .set(user.toMap())
            .timeout(const Duration(seconds: 4));
      } catch (_) {}
      _cachedUser = user;
      return user;
    } on fb_auth.FirebaseAuthException catch (e) {
      throw AuthFriendlyException(_mapFirebaseAuthError(e));
    }
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    try {
      if (!_googleInitialized) {
        await _googleSignIn.initialize(serverClientId: _webServerClientId);
        _googleInitialized = true;
      }

      final googleAccount = await _googleSignIn.authenticate();
      final authTokens = googleAccount.authentication;
      final idToken = authTokens.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthFriendlyException(
          'تعذر الحصول على رمز المصادقة من جوجل، أعد المحاولة.',
        );
      }

      final cred = fb_auth.GoogleAuthProvider.credential(idToken: idToken);
      final userCred = await _auth.signInWithCredential(cred);
      final fbUser = userCred.user!;
      final email = fbUser.email ?? googleAccount.email;
      final isAdmin = _isAdminEmail(email);

      AppUser resolvedUser = AppUser(
        uid: fbUser.uid,
        name: _resolveDisplayName(
          fbUser.displayName,
          email,
          googleAccount.displayName,
        ),
        email: email,
        phone: fbUser.phoneNumber ?? '',
        role: isAdmin ? 'admin' : 'user',
        avatarUrl: fbUser.photoURL ?? googleAccount.photoUrl,
        createdAt: DateTime.now(),
      );

      try {
        final docRef = _firestore.collection('users').doc(fbUser.uid);
        final doc = await docRef.get().timeout(const Duration(seconds: 4));
        if (doc.exists && doc.data() != null) {
          var loaded = AppUser.fromMap(doc.data()!, docId: fbUser.uid);
          final fixedName = _resolveDisplayName(
            loaded.name,
            email,
            fbUser.displayName ?? googleAccount.displayName,
          );
          final updates = <String, dynamic>{};
          if (isAdmin && !loaded.isAdmin) {
            loaded = loaded.copyWith(role: 'admin');
            updates['role'] = 'admin';
          }
          if (fixedName != loaded.name) {
            loaded = loaded.copyWith(name: fixedName);
            updates['name'] = fixedName;
          }
          if (updates.isNotEmpty) {
            unawaited(docRef.set(updates, SetOptions(merge: true)));
          }
          resolvedUser = loaded;
        } else {
          unawaited(docRef.set(resolvedUser.toMap(), SetOptions(merge: true)));
        }
      } catch (_) {}

      _cachedUser = resolvedUser;
      return resolvedUser;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFriendlyException('تم إلغاء تسجيل الدخول بحساب جوجل');
      }
      throw AuthFriendlyException(
        'تعذر تسجيل الدخول بحساب جوجل (${e.code.name})',
      );
    } on fb_auth.FirebaseAuthException catch (e) {
      throw AuthFriendlyException(_mapFirebaseAuthError(e));
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on fb_auth.FirebaseAuthException catch (e) {
      throw AuthFriendlyException(_mapFirebaseAuthError(e));
    }
  }

  String _mapFirebaseAuthError(fb_auth.FirebaseAuthException e) {
    return switch (e.code) {
      'invalid-credential' ||
      'wrong-password' =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة. (إذا كنت سجلت بحساب جوجل استخدم زر الدخول بجوجل)',
      'user-not-found' => 'لا يوجد حساب مسجل بهذا البريد الإلكتروني',
      'invalid-email' => 'صيغة البريد الإلكتروني غير صحيحة',
      'email-already-in-use' => 'هذا البريد الإلكتروني مسجل بالفعل',
      'weak-password' => 'كلمة المرور ضعيفة، استخدم 6 أحرف على الأقل',
      'user-disabled' => 'تم إيقاف هذا الحساب من الإدارة',
      'too-many-requests' =>
      'تم تنفيذ محاولات كثيرة متتالية، انتظر دقيقة وأعد المحاولة',
      'network-request-failed' => 'تأكد من اتصالك بالإنترنت وأعد المحاولة',
      'account-exists-with-different-credential' =>
      'هذا البريد مسجل بطريقة دخول أخرى، جرّب الدخول بجوجل أو البريد',
      _ => e.message ?? 'حدث خطأ في المصادقة، حاول مرة أخرى',
    };
  }

  @override
  Future<void> switchUser(AppUser user) async {
    _cachedUser = user;
  }

  @override
  Future<AppUser> updateProfileAvatar(String avatarUrl) async {
    final user = _cachedUser;
    final uid = _auth.currentUser?.uid ?? user?.uid ?? '';
    if (user == null || uid.isEmpty) {
      throw const AuthFriendlyException('يرجى تسجيل الدخول أولاً');
    }
    final updated = user.copyWith(avatarUrl: avatarUrl);
    _cachedUser = updated;
    await _firestore.collection('users').doc(uid).set(
      {'avatarUrl': avatarUrl},
      SetOptions(merge: true),
    );
    return updated;
  }

  @override
  Future<AppUser> updateProfileData({
    required String name,
    required String phone,
    required String department,
  }) async {
    final user = _cachedUser;
    final uid = _auth.currentUser?.uid ?? user?.uid ?? '';
    if (user == null || uid.isEmpty) {
      throw const AuthFriendlyException('يرجى تسجيل الدخول أولاً');
    }
    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    final cleanDepartment = department.trim();

    final updated = user.copyWith(
      name: cleanName,
      phone: cleanPhone,
      department: cleanDepartment,
    );
    _cachedUser = updated;

    try {
      await _auth.currentUser?.updateDisplayName(cleanName);
    } catch (_) {}

    await _firestore.collection('users').doc(uid).set(
      {
        'name': cleanName,
        'phone': cleanPhone,
        'department': cleanDepartment,
      },
      SetOptions(merge: true),
    );
    return updated;
  }

  @override
  Future<void> setPresence({required bool isOnline}) async {
    final uid = _auth.currentUser?.uid ?? _cachedUser?.uid;
    if (uid == null || uid.isEmpty) return;
    final now = DateTime.now();
    _cachedUser = _cachedUser?.copyWith(isOnline: isOnline, lastSeen: now);
    try {
      await _firestore.collection('users').doc(uid).set(
        {
          'isOnline': isOnline,
          'lastSeen': now.toIso8601String(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  @override
  Future<void> signOut() async {
    unawaited(setPresence(isOnline: false));
    _cachedUser = null;
    try {
      if (_googleInitialized) {
        await _googleSignIn.signOut().timeout(const Duration(seconds: 2));
      }
    } catch (_) {}
    try {
      await _auth.signOut().timeout(const Duration(seconds: 2));
    } catch (_) {}
  }
}