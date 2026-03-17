import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/user_model.dart';
import '../../../main.dart' show firebaseInitializedProvider;

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  // Only ever call `FirebaseAuth.instance` after the app has been
  // initialised.  on start-up we override `firebaseInitializedProvider`
  // based on the result of `Firebase.initializeApp()` so consumers can
  // fall back to an in-memory fake.  without this guard a failed
  // initialisation would still hit `FirebaseAuth.instance` (see the
  // stack trace in the user's screenshot) which throws the "No Firebase
  // App [DEFAULT] has been created" error.
  final initialized = ref.watch(firebaseInitializedProvider);
  if (!initialized) {
    // throw a clear error so that callers know they shouldn't be
    // reaching for this provider when Firebase isn't available.  the
    // repository handles this case by also checking `initialized`.
    throw StateError('FirebaseAuth requested but Firebase not initialised');
  }

  return FirebaseAuth.instance;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  // if Firebase failed to initialise we'll fall back to a fake in-memory
  // implementation so the UI can still navigate.  when `initialized ==
  // false` we must not touch any Firebase APIs at all; the `firebaseAuth`
  // provider above already guards itself and will throw if accessed.
  final initialized = ref.watch(firebaseInitializedProvider);
  return AuthRepository(
    auth: initialized ? ref.read(firebaseAuthProvider) : null,
    firestore: initialized ? FirebaseFirestore.instance : null,
    useFake: !initialized,
  );
});

final authStateChangeProvider = StreamProvider<UserModel?>((ref) {
  // this provider isn’t really used anywhere else today, but keep
  // the signature aligned with AuthRepository for completeness.
  final repo = ref.read(authRepositoryProvider);
  return repo.authStateChange;
});

final usersStreamProvider = StreamProvider.autoDispose<List<UserModel>>((ref) {
  return ref.watch(authRepositoryProvider).getUsers();
});

class AuthRepository {
  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;
  final bool _useFake;

  // fake storage
  final Map<String, String> _fakePasswords = {};
  final Map<String, UserModel> _fakeUsers = {};
  UserModel? _fakeCurrentUser;
  final _fakeAuthStateController = StreamController<UserModel?>.broadcast();

  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    bool useFake = false,
  }) : _auth = auth,
       _firestore = firestore,
       _useFake = useFake {
    if (_useFake) {
      // seed a default dummy account so you can log in without signing up
      const dummyEmail = 'user@example.com';
      const dummyPassword = 'password';
      final dummyUser = UserModel(
        uid: 'fake-uid',
        email: dummyEmail,
        username: 'user',
        profilePhotoUrl: '',
        bio: '',
        followers: [],
        following: [],
      );
      _fakeUsers[dummyEmail] = dummyUser;
      _fakePasswords[dummyEmail] = dummyPassword;
      _fakeCurrentUser = null;
      _fakeAuthStateController.add(null);
    } else {
      // runtime sanity checks: a non-fake repository needs both auth and
      // firestore.  the provider ensures the values are passed correctly,
      // but this makes the invariant explicit for later maintenance.
      assert(_auth != null, 'non-fake AuthRepository created without auth');
      assert(
        _firestore != null,
        'non-fake AuthRepository created without a Firestore instance',
      );
    }
  }

  Stream<UserModel?> get authStateChange {
    if (_useFake) {
      return _fakeAuthStateController.stream;
    }
    // _auth is non-null whenever !_useFake due to constructor assertion.
    return _auth!.authStateChanges().map((u) {
      if (u == null) return null;
      return UserModel(
        uid: u.uid,
        email: u.email ?? '',
        username: '',
        profilePhotoUrl: '',
        bio: '',
        followers: [],
        following: [],
      );
    });
  }

  UserModel? get currentUser {
    if (_useFake) {
      return _fakeCurrentUser;
    }
    // `_auth` guaranteed non-null here.
    final u = _auth!.currentUser;
    if (u == null) return null;
    return UserModel(
      uid: u.uid,
      email: u.email ?? '',
      username: '',
      profilePhotoUrl: '',
      bio: '',
      followers: [],
      following: [],
    );
  }

  Future<UserModel?> getUserData(String uid) async {
    if (_useFake) {
      try {
        return _fakeUsers.values.firstWhere((u) => u.uid == uid);
      } catch (_) {
        return null;
      }
    }
    final doc = await _firestore!.collection('users').doc(uid).get();
    if (doc.exists) {
      return UserModel.fromMap(doc.data()!);
    }
    return null;
  }

  /// Stream of all users (for search). Fake repo returns empty list.
  Stream<List<UserModel>> getUsers() {
    if (_useFake) {
      return Stream.value(_fakeUsers.values.toList());
    }
    return _firestore!.collection('users').snapshots().map((snap) {
      return snap.docs.map((d) => UserModel.fromMap(d.data())).toList();
    });
  }

  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String username,
  }) async {
    if (_useFake) {
      // simple in-memory signup
      if (_fakeUsers.containsKey(email)) {
        throw Exception('Email already in use');
      }
      final uid = 'fake-${DateTime.now().millisecondsSinceEpoch}';
      final userModel = UserModel(
        uid: uid,
        email: email,
        username: username,
        profilePhotoUrl: '',
        bio: '',
        followers: [],
        following: [],
      );
      _fakeUsers[email] = userModel;
      _fakePasswords[email] = password;
      _fakeCurrentUser = userModel;
      _fakeAuthStateController.add(userModel);
      return;
    }

    try {
      // `_auth` is non-null because we're in the non-fake path.
      final userCredential = await _auth!.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final userModel = UserModel(
        uid: userCredential.user!.uid,
        email: email,
        username: username,
        profilePhotoUrl: '',
        bio: '',
        followers: [],
        following: [],
      );

      await _firestore!
          .collection('users')
          .doc(userCredential.user!.uid)
          .set(userModel.toMap());
    } catch (e) {
      // Re-throw to be handled by the UI layer; include original message
      throw Exception('Failed to sign up: ${e.toString()}');
    }
  }

  Future<void> logInWithEmail({
    required String email,
    required String password,
  }) async {
    if (_useFake) {
      final user = _fakeUsers[email];
      final storedPwd = _fakePasswords[email];
      if (user == null || storedPwd != password) {
        throw Exception('Invalid credentials');
      }
      _fakeCurrentUser = user;
      _fakeAuthStateController.add(user);
      return;
    }

    try {
      // `_auth` is non-null outside the fake path.
      await _auth!.signInWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      throw Exception('Failed to log in: ${e.toString()}');
    }
  }

  Future<void> signOut() async {
    if (_useFake) {
      _fakeCurrentUser = null;
      _fakeAuthStateController.add(null);
      return;
    }
    await _auth!.signOut();
  }

  /// Update user profile information.  Any parameter left null will be
  /// ignored.  If [profileImage] is provided the file will be uploaded to
  /// Firebase Storage and the resulting download URL saved on the
  /// Firestore document.  This mirrors the behaviour of
  /// [createPost] in the post repository but is scoped to the
  /// `users` collection.
  Future<void> updateUser({
    required String uid,
    String? username,
    String? bio,
    File? profileImage,
  }) async {
    if (_useFake) {
      // Update the in-memory fake user.
      final existing = _fakeUsers.values.firstWhere(
        (u) => u.uid == uid,
        orElse: () => UserModel(
          uid: uid,
          email: '',
          username: '',
          profilePhotoUrl: '',
          bio: '',
          followers: [],
          following: [],
        ),
      );
      final updated = UserModel(
        uid: existing.uid,
        email: existing.email,
        username: username ?? existing.username,
        profilePhotoUrl: profileImage?.path ?? existing.profilePhotoUrl,
        bio: bio ?? existing.bio,
        followers: existing.followers,
        following: existing.following,
      );
      // save back
      _fakeUsers[existing.email] = updated;
      if (_fakeCurrentUser?.uid == uid) {
        _fakeCurrentUser = updated;
        _fakeAuthStateController.add(updated);
      }
      return;
    }

    // Real Firebase implementation.
    final updateData = <String, dynamic>{};
    if (username != null) updateData['username'] = username;
    if (bio != null) updateData['bio'] = bio;

    if (profileImage != null) {
      // upload to storage and get url
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_photos')
          .child('$uid.jpg');
      await storageRef.putFile(profileImage);
      final url = await storageRef.getDownloadURL();
      updateData['profilePhotoUrl'] = url;
    }

    if (updateData.isNotEmpty) {
      await _firestore!.collection('users').doc(uid).update(updateData);
    }
  }
}
