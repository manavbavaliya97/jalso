import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../main.dart' show firebaseInitializedProvider;

import '../../../core/models/comment_model.dart';
import '../../../core/models/post_model.dart';

// Public interface used by the rest of the app.  This allows us to swap
// out a fake implementation when Firebase isn’t configured, without ever
// touching code outside this file.
abstract class PostRepository {
  Stream<List<PostModel>> getPosts();
  Stream<List<PostModel>> getUserPosts(String uid);
  Future<void> createPost({
    required String uid,
    required String username,
    required String profilePhotoUrl,
    required String description,
    required String imagePath,
  });
  Future<void> toggleLike(String postId, String uid);
  Stream<List<CommentModel>> getComments(String postId);
  Future<void> addComment({
    required String postId,
    required String uid,
    required String username,
    required String userProfilePhotoUrl,
    required String text,
  });
}

final postRepositoryProvider = Provider<PostRepository>((ref) {
  final initialized = ref.watch(firebaseInitializedProvider);
  if (!initialized) {
    // returning the fake avoids any Firebase calls entirely
    return FakePostRepository();
  }
  return FirebasePostRepository(
    firestore: FirebaseFirestore.instance,
    storage: FirebaseStorage.instance,
  );
});

/// A no-op implementation used when Firebase isn’t available.  It never
/// touches `Firebase*` objects so it’s safe to construct before
/// `initializeApp()` has completed.
class FakePostRepository implements PostRepository {
  // in-memory state so the UI can exercise likes/comments/share even
  // when Firebase isn’t configured.
  final _postsController = StreamController<List<PostModel>>.broadcast();
  final List<PostModel> _posts = [];
  final Map<String, List<CommentModel>> _comments = {};
  final Map<String, StreamController<List<CommentModel>>> _commentControllers =
      {};

  FakePostRepository() {
    // seed a dummy post so the feed never appears empty during development
    final now = DateTime.now();
    final dummy = PostModel(
      id: 'dummy',
      uid: 'fake-uid',
      username: 'demouser',
      profilePhotoUrl: '',
      description:
          'Welcome to Jalso! This is a dummy post – feel free to like, comment, share or save it while you try things out.',
      mediaUrl: '',
      likes: [],
      commentCount: 0,
      createdAt: now,
    );
    _posts.add(dummy);
    _postsController.add(List.unmodifiable(_posts));
  }

  @override
  Stream<List<PostModel>> getPosts() => _postsController.stream;

  @override
  Stream<List<PostModel>> getUserPosts(String uid) {
    return _postsController.stream.map(
      (posts) => posts.where((p) => p.uid == uid).toList(),
    );
  }

  @override
  Future<void> createPost({
    required String uid,
    required String username,
    required String profilePhotoUrl,
    required String description,
    required String imagePath,
  }) async {
    // for fake repo we just add another post to the list
    final post = PostModel(
      id: 'fake-${DateTime.now().millisecondsSinceEpoch}',
      uid: uid,
      username: username,
      profilePhotoUrl: profilePhotoUrl,
      description: description,
      mediaUrl: imagePath, // assume this is a local path
      likes: [],
      commentCount: 0,
      createdAt: DateTime.now(),
    );
    _posts.insert(0, post);
    _postsController.add(List.unmodifiable(_posts));
  }

  @override
  Future<void> toggleLike(String postId, String uid) async {
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;
    final post = _posts[idx];
    final likes = List<String>.from(post.likes);
    if (likes.contains(uid)) {
      likes.remove(uid);
    } else {
      likes.add(uid);
    }
    _posts[idx] = PostModel(
      id: post.id,
      uid: post.uid,
      username: post.username,
      profilePhotoUrl: post.profilePhotoUrl,
      description: post.description,
      mediaUrl: post.mediaUrl,
      likes: likes,
      commentCount: post.commentCount,
      createdAt: post.createdAt,
    );
    _postsController.add(List.unmodifiable(_posts));
  }

  @override
  Stream<List<CommentModel>> getComments(String postId) {
    if (!_commentControllers.containsKey(postId)) {
      _commentControllers[postId] =
          StreamController<List<CommentModel>>.broadcast();
      _comments[postId] = [];
      _commentControllers[postId]!.add(List.unmodifiable(_comments[postId]!));
    }
    return _commentControllers[postId]!.stream;
  }

  @override
  Future<void> addComment({
    required String postId,
    required String uid,
    required String username,
    required String userProfilePhotoUrl,
    required String text,
  }) async {
    final list = _comments.putIfAbsent(postId, () => []);
    final comment = CommentModel(
      id: 'fake-comment-${DateTime.now().millisecondsSinceEpoch}',
      postId: postId,
      uid: uid,
      username: username,
      userProfilePhotoUrl: userProfilePhotoUrl,
      text: text,
      likes: [],
      createdAt: DateTime.now(),
    );
    list.add(comment);
    // update post's commentCount too
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx != -1) {
      final original = _posts[idx];
      _posts[idx] = PostModel(
        id: original.id,
        uid: original.uid,
        username: original.username,
        profilePhotoUrl: original.profilePhotoUrl,
        description: original.description,
        mediaUrl: original.mediaUrl,
        likes: original.likes,
        commentCount: original.commentCount + 1,
        createdAt: original.createdAt,
      );
      _postsController.add(List.unmodifiable(_posts));
    }
    _commentControllers[postId]?.add(List.unmodifiable(list));
  }
}

/// Real implementation backed by Firestore/Storage.
class FirebasePostRepository implements PostRepository {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  FirebasePostRepository({
    required FirebaseFirestore firestore,
    required FirebaseStorage storage,
  }) : _firestore = firestore,
       _storage = storage;

  @override
  Stream<List<PostModel>> getPosts() {
    return _firestore
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => PostModel.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  @override
  Stream<List<PostModel>> getUserPosts(String uid) {
    return _firestore
        .collection('posts')
        .where('uid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => PostModel.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  @override
  Future<void> createPost({
    required String uid,
    required String username,
    required String profilePhotoUrl,
    required String description,
    required String imagePath,
  }) async {
    try {
      final storageRef = _storage
          .ref()
          .child('posts')
          .child('${DateTime.now().millisecondsSinceEpoch}.jpg');
      final uploadTask = await storageRef.putFile(File(imagePath));
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      final postRef = _firestore.collection('posts').doc();
      final post = PostModel(
        id: postRef.id,
        uid: uid,
        username: username,
        profilePhotoUrl: profilePhotoUrl,
        description: description,
        mediaUrl: downloadUrl,
        likes: [],
        commentCount: 0,
        createdAt: DateTime.now(),
      );

      await postRef.set(post.toMap());
    } catch (e) {
      throw Exception('Failed to create post: $e');
    }
  }

  @override
  Future<void> toggleLike(String postId, String uid) async {
    final docRef = _firestore.collection('posts').doc(postId);
    final docSnap = await docRef.get();

    if (docSnap.exists) {
      final likes = List<String>.from(docSnap.data()?['likes'] ?? []);
      if (likes.contains(uid)) {
        await docRef.update({
          'likes': FieldValue.arrayRemove([uid]),
        });
      } else {
        await docRef.update({
          'likes': FieldValue.arrayUnion([uid]),
        });
      }
    }
  }

  @override
  Stream<List<CommentModel>> getComments(String postId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => CommentModel.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  @override
  Future<void> addComment({
    required String postId,
    required String uid,
    required String username,
    required String userProfilePhotoUrl,
    required String text,
  }) async {
    final commentRef = _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc();
    final comment = CommentModel(
      id: commentRef.id,
      postId: postId,
      uid: uid,
      username: username,
      userProfilePhotoUrl: userProfilePhotoUrl,
      text: text,
      likes: [],
      createdAt: DateTime.now(),
    );

    await _firestore.runTransaction((transaction) async {
      final postRef = _firestore.collection('posts').doc(postId);

      transaction.set(commentRef, comment.toMap());
      transaction.update(postRef, {'commentCount': FieldValue.increment(1)});
    });
  }
}
