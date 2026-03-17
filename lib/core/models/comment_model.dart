import 'package:cloud_firestore/cloud_firestore.dart';

class CommentModel {
  final String id;
  final String postId;
  final String uid;
  final String username;
  final String userProfilePhotoUrl;
  final String text;
  final List<String> likes;
  final DateTime createdAt;

  CommentModel({
    required this.id,
    required this.postId,
    required this.uid,
    required this.username,
    required this.userProfilePhotoUrl,
    required this.text,
    required this.likes,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'postId': postId,
      'uid': uid,
      'username': username,
      'userProfilePhotoUrl': userProfilePhotoUrl,
      'text': text,
      'likes': likes,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory CommentModel.fromMap(Map<String, dynamic> map, String documentId) {
    return CommentModel(
      id: documentId,
      postId: map['postId'] ?? '',
      uid: map['uid'] ?? '',
      username: map['username'] ?? '',
      userProfilePhotoUrl: map['userProfilePhotoUrl'] ?? '',
      text: map['text'] ?? '',
      likes: List<String>.from(map['likes'] ?? []),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
