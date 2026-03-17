import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../main.dart' show firebaseInitializedProvider;
import '../../../core/models/story_model.dart';

abstract class StoryRepository {
  Future<void> uploadStory({
    required String uid,
    required String username,
    required String profilePhotoUrl,
    required String imagePath,
  });
  Stream<List<StoryModel>> getStories();
}

final storyRepositoryProvider = Provider<StoryRepository>((ref) {
  final initialized = ref.watch(firebaseInitializedProvider);
  if (!initialized) {
    return FakeStoryRepository();
  }
  return FirebaseStoryRepository(
    firestore: FirebaseFirestore.instance,
    storage: FirebaseStorage.instance,
  );
});

/// Stream of all stories (newest first). Use in StoryBar to show and open real stories.
final storiesStreamProvider = StreamProvider.autoDispose<List<StoryModel>>((ref) {
  return ref.watch(storyRepositoryProvider).getStories();
});

class FakeStoryRepository implements StoryRepository {
  @override
  Future<void> uploadStory({
    required String uid,
    required String username,
    required String profilePhotoUrl,
    required String imagePath,
  }) async {
    // Simulate network delay
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }

  @override
  Stream<List<StoryModel>> getStories() =>
      Stream.value([]);
}

class FirebaseStoryRepository implements StoryRepository {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  FirebaseStoryRepository({
    required FirebaseFirestore firestore,
    required FirebaseStorage storage,
  })  : _firestore = firestore,
        _storage = storage;

  @override
  Future<void> uploadStory({
    required String uid,
    required String username,
    required String profilePhotoUrl,
    required String imagePath,
  }) async {
    final storageRef = _storage
        .ref()
        .child('stories')
        .child('${DateTime.now().millisecondsSinceEpoch}.jpg');
    final uploadTask = await storageRef.putFile(File(imagePath));
    final downloadUrl = await uploadTask.ref.getDownloadURL();

    final storyRef = _firestore.collection('stories').doc();
    final story = StoryModel(
      id: storyRef.id,
      uid: uid,
      username: username,
      profilePhotoUrl: profilePhotoUrl,
      mediaUrl: downloadUrl,
      createdAt: DateTime.now(),
    );

    await storyRef.set(story.toMap());
  }

  @override
  Stream<List<StoryModel>> getStories() {
    return _firestore
        .collection('stories')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => StoryModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }
}
