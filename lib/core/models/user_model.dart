class UserModel {
  final String uid;
  final String email;
  final String username;
  final String profilePhotoUrl;
  final String bio;
  final List<String> followers;
  final List<String> following;

  UserModel({
    required this.uid,
    required this.email,
    required this.username,
    required this.profilePhotoUrl,
    required this.bio,
    required this.followers,
    required this.following,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'username': username,
      'profilePhotoUrl': profilePhotoUrl,
      'bio': bio,
      'followers': followers,
      'following': following,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      username: map['username'] ?? '',
      profilePhotoUrl: map['profilePhotoUrl'] ?? '',
      bio: map['bio'] ?? '',
      followers: List<String>.from(map['followers'] ?? []),
      following: List<String>.from(map['following'] ?? []),
    );
  }
}
