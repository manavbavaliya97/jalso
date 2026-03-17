import 'package:cloud_firestore/cloud_firestore.dart';

class ReelModel {
  final String id;
  final String uid;
  final String username;
  final String profilePhotoUrl;
  final String videoUrl;
  final String caption;
  final List<String> likes;
  final int commentCount;
  final DateTime createdAt;

  ReelModel({
    required this.id,
    required this.uid,
    required this.username,
    required this.profilePhotoUrl,
    required this.videoUrl,
    required this.caption,
    required this.likes,
    required this.commentCount,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'username': username,
      'profilePhotoUrl': profilePhotoUrl,
      'videoUrl': videoUrl,
      'caption': caption,
      'likes': likes,
      'commentCount': commentCount,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ReelModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ReelModel(
      id: documentId,
      uid: map['uid'] ?? '',
      username: map['username'] ?? '',
      profilePhotoUrl: map['profilePhotoUrl'] ?? '',
      videoUrl: map['videoUrl'] ?? '',
      caption: map['caption'] ?? '',
      likes: List<String>.from(map['likes'] ?? []),
      commentCount: map['commentCount'] ?? 0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
