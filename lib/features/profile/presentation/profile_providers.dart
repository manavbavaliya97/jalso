import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_repository.dart';
import '../../feed/data/post_repository.dart';
import '../../../core/models/user_model.dart';
import '../../../core/models/post_model.dart';

/// Stream of posts made by a particular user.
final userPostsProvider = StreamProvider.family<List<PostModel>, String>((
  ref,
  uid,
) {
  return ref.watch(postRepositoryProvider).getUserPosts(uid);
});

/// Load the Firestore user document for the given uid.
final userDataProvider = FutureProvider.family<UserModel?, String>((ref, uid) {
  return ref.watch(authRepositoryProvider).getUserData(uid);
});
