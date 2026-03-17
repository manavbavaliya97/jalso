import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../main.dart' show firebaseInitializedProvider;
import '../../../core/models/reel_model.dart';

abstract class ReelRepository {
  Future<void> uploadReel({
    required String uid,
    required String username,
    required String profilePhotoUrl,
    required String videoPath,
    required String caption,
  });
  Stream<List<ReelModel>> getReels();
}

final reelRepositoryProvider = Provider<ReelRepository>((ref) {
  final initialized = ref.watch(firebaseInitializedProvider);
  if (!initialized) {
    return FakeReelRepository();
  }
  return FirebaseReelRepository(
    firestore: FirebaseFirestore.instance,
    storage: FirebaseStorage.instance,
  );
});

final reelsStreamProvider =
    StreamProvider.autoDispose<List<ReelModel>>((ref) {
  return ref.watch(reelRepositoryProvider).getReels();
});

class FakeReelRepository implements ReelRepository {
  @override
  Future<void> uploadReel({
    required String uid,
    required String username,
    required String profilePhotoUrl,
    required String videoPath,
    required String caption,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }

  @override
  Stream<List<ReelModel>> getReels() => Stream.value([]);
}

class FirebaseReelRepository implements ReelRepository {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  FirebaseReelRepository({
    required FirebaseFirestore firestore,
    required FirebaseStorage storage,
  })  : _firestore = firestore,
        _storage = storage;

  @override
  Future<void> uploadReel({
    required String uid,
    required String username,
    required String profilePhotoUrl,
    required String videoPath,
    required String caption,
  }) async {
    final ext = videoPath.split('.').last;
    if (ext.isEmpty) throw Exception('Invalid video path');
    final storageRef = _storage
        .ref()
        .child('reels')
        .child('${DateTime.now().millisecondsSinceEpoch}.$ext');
    await storageRef.putFile(File(videoPath));
    final videoUrl = await storageRef.getDownloadURL();

    final reelRef = _firestore.collection('reels').doc();
    final reel = ReelModel(
      id: reelRef.id,
      uid: uid,
      username: username,
      profilePhotoUrl: profilePhotoUrl,
      videoUrl: videoUrl,
      caption: caption,
      likes: [],
      commentCount: 0,
      createdAt: DateTime.now(),
    );
    await reelRef.set(reel.toMap());
  }

  @override
  Stream<List<ReelModel>> getReels() {
    return _firestore
        .collection('reels')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ReelModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }
}
