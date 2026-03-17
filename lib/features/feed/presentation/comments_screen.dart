import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../data/post_repository.dart';
import '../../auth/data/auth_repository.dart';
import '../../../../core/models/comment_model.dart';

final commentsProvider = StreamProvider.family<List<CommentModel>, String>((
  ref,
  postId,
) {
  return ref.read(postRepositoryProvider).getComments(postId);
});

class CommentsScreen extends ConsumerStatefulWidget {
  final String postId;

  const CommentsScreen({super.key, required this.postId});

  @override
  ConsumerState<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends ConsumerState<CommentsScreen> {
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final commentsAsync = ref.watch(commentsProvider(widget.postId));
    final currentUser = ref.read(authRepositoryProvider).currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Comments')),
      body: Column(
        children: [
          Expanded(
            child: commentsAsync.when(
              data: (comments) {
                if (comments.isEmpty) {
                  return const Center(child: Text('No comments yet'));
                }
                return ListView.builder(
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    final comment = comments[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.primaryColor.withAlpha(
                          (0.2 * 0xFF).round(),
                        ),
                        backgroundImage: comment.userProfilePhotoUrl.isNotEmpty
                            ? NetworkImage(comment.userProfilePhotoUrl)
                            : null,
                        child: comment.userProfilePhotoUrl.isEmpty
                            ? const Icon(
                                Icons.person,
                                color: AppTheme.primaryColor,
                              )
                            : null,
                      ),
                      title: RichText(
                        text: TextSpan(
                          style: DefaultTextStyle.of(context).style,
                          children: [
                            TextSpan(
                              text: '${comment.username} ',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextSpan(text: comment.text),
                          ],
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Row(
                          children: [
                            Text(
                              _formatTimestamp(comment.createdAt),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.favorite_border, size: 16),
                        onPressed: () {},
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Center(child: Text('Error: $e')),
            ),
          ),
          const Divider(),
          Padding(
            padding: EdgeInsets.only(
              left: 16.0,
              right: 16.0,
              bottom: MediaQuery.of(context).padding.bottom + 8.0,
              top: 8.0,
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.primaryColor.withAlpha(
                    (0.2 * 0xFF).round(),
                  ),
                  child: const Icon(Icons.person, color: AppTheme.primaryColor),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: InputDecoration(
                      hintText: 'Add a comment...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: (currentUser == null && widget.postId != 'dummy')
                      ? null
                      : () async {
                          if (_commentController.text.isNotEmpty) {
                            final text = _commentController.text;
                            _commentController.clear();
                            FocusScope.of(context).unfocus();

                            final uid = currentUser?.uid ?? 'fake-uid';
                            final username =
                                currentUser?.username ?? 'demouser';
                            final profilePhotoUrl =
                                currentUser?.profilePhotoUrl ?? '';

                            await ref
                                .read(postRepositoryProvider)
                                .addComment(
                                  postId: widget.postId,
                                  uid: uid,
                                  username: username,
                                  userProfilePhotoUrl: profilePhotoUrl,
                                  text: text,
                                );
                          }
                        },
                  child: const Text('Post'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inDays > 0) {
      return '${diff.inDays}d';
    } else if (diff.inHours > 0) {
      return '${diff.inHours}h';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes}m';
    }
    return 'Just now';
  }
}
