import 'package:cloud_firestore/cloud_firestore.dart';

class PostModel {
  final String id;
  final String uid; // Creator's user ID
  final String username;
  final String profilePhotoUrl;
  final String description;
  final String mediaUrl; // Image or Video URL
  final List<String> likes; // List of UIDs who liked it
  final int commentCount;
  final DateTime createdAt;

  PostModel({
    required this.id,
    required this.uid,
    required this.username,
    required this.profilePhotoUrl,
    required this.description,
    required this.mediaUrl,
    required this.likes,
    required this.commentCount,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uid': uid,
      'username': username,
      'profilePhotoUrl': profilePhotoUrl,
      'description': description,
      'mediaUrl': mediaUrl,
      'likes': likes,
      'commentCount': commentCount,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory PostModel.fromMap(Map<String, dynamic> map, String documentId) {
    return PostModel(
      id: documentId,
      uid: map['uid'] ?? '',
      username: map['username'] ?? '',
      profilePhotoUrl: map['profilePhotoUrl'] ?? '',
      description: map['description'] ?? '',
      mediaUrl: map['mediaUrl'] ?? '',
      likes: List<String>.from(map['likes'] ?? []),
      commentCount: map['commentCount'] ?? 0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
