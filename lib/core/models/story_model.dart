import 'package:cloud_firestore/cloud_firestore.dart';

class StoryModel {
  final String id;
  final String uid;
  final String username;
  final String profilePhotoUrl;
  final String mediaUrl;
  final DateTime createdAt;

  StoryModel({
    required this.id,
    required this.uid,
    required this.username,
    required this.profilePhotoUrl,
    required this.mediaUrl,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'username': username,
      'profilePhotoUrl': profilePhotoUrl,
      'mediaUrl': mediaUrl,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory StoryModel.fromMap(Map<String, dynamic> map, String documentId) {
    return StoryModel(
      id: documentId,
      uid: map['uid'] ?? '',
      username: map['username'] ?? '',
      profilePhotoUrl: map['profilePhotoUrl'] ?? '',
      mediaUrl: map['mediaUrl'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
