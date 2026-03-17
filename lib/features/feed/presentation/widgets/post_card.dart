import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';

// ignore: deprecated_member_use

import '../../../../core/theme/app_theme.dart';
import '../../../../core/models/post_model.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../feed/data/post_repository.dart';
import '../comments_screen.dart';

class PostCard extends ConsumerStatefulWidget {
  final PostModel post;

  const PostCard({super.key, required this.post});

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> {
  // local state used only when displaying the built‑in dummy post.  the
  // real repository already handles likes/comments/etc, but during
  // development we allow the dummy to be interacted with even when there
  // isn’t a logged in user.
  bool _localLiked = false;
  bool _localSaved =
      false; // bookmark toggle for dummy (or any post if we want)

  @override
  void initState() {
    super.initState();
    if (widget.post.id == 'dummy') {
      _localLiked = widget.post.likes.isNotEmpty;
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final authRepo = ref.read(authRepositoryProvider);

    // current user may be null when not signed in
    final currentUser = authRepo.currentUser;
    final isDummy = post.id == 'dummy';
    // whether the heart should be filled
    final isLiked = isDummy
        ? _localLiked
        : (currentUser != null && post.likes.contains(currentUser.uid));

    // like count displayed on the card; dummy uses our local state when
    // there's no backend user, otherwise ask the model.
    final int likeCount = post.id == 'dummy'
        ? (_localLiked ? 1 : 0)
        : post.likes.length;

    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.primaryColor.withAlpha(
                    (0.2 * 0xFF).round(),
                  ),
                  backgroundImage: post.profilePhotoUrl.isNotEmpty
                      ? CachedNetworkImageProvider(post.profilePhotoUrl)
                      : null,
                  child: post.profilePhotoUrl.isEmpty
                      ? const Icon(Icons.person, color: AppTheme.primaryColor)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    post.username,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(icon: const Icon(Icons.more_vert), onPressed: () {}),
              ],
            ),
          ),

          // Image
          if (post.mediaUrl.isNotEmpty) ...[
            Container(
              constraints: const BoxConstraints(minHeight: 250, maxHeight: 500),
              width: double.infinity,
              color: Colors.grey.shade200,
              child: CachedNetworkImage(
                imageUrl: post.mediaUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) =>
                    const Center(child: CircularProgressIndicator()),
                errorWidget: (context, url, error) => const Icon(Icons.error),
              ),
            ),
          ],

          // Actions
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    isLiked ? Icons.favorite : Icons.favorite_border,
                    color: isLiked ? Colors.red : null,
                  ),
                  onPressed: currentUser == null && !isDummy
                      ? null
                      : () {
                          if (isDummy && currentUser == null) {
                            // keep the like purely local so developers can
                            // experiment without signing in
                            setState(() {
                              _localLiked = !_localLiked;
                            });
                          } else if (currentUser != null) {
                            ref
                                .read(postRepositoryProvider)
                                .toggleLike(post.id, currentUser.uid);
                          }
                        },
                ),
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CommentsScreen(postId: post.id),
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.send_outlined),
                  onPressed: () {
                    // share the post url/description
                    SharePlus.instance.share(
                      ShareParams(
                        text:
                            '${post.username} says: ${post.description}\n${post.mediaUrl}',
                      ),
                    );
                  },
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(
                    _localSaved ? Icons.bookmark : Icons.bookmark_border,
                  ),
                  onPressed: () {
                    setState(() {
                      _localSaved = !_localSaved;
                    });
                  },
                ),
              ],
            ),
          ),

          // Likes Count
          if (likeCount > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                '$likeCount likes',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),

          // Caption
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 4.0,
            ),
            child: RichText(
              text: TextSpan(
                style: DefaultTextStyle.of(context).style,
                children: [
                  TextSpan(
                    text: '\${post.username} ',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: post.description),
                ],
              ),
            ),
          ),

          // Comments link
          if (post.commentCount > 0)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 4.0,
              ),
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CommentsScreen(postId: post.id),
                    ),
                  );
                },
                child: Text(
                  'View all \${post.commentCount} comments',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
            ),

          // Timestamp
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              _formatTimestamp(post.createdAt),
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final difference = DateTime.now().difference(timestamp);
    if (difference.inDays > 0) {
      return '\${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '\${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '\${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }
}
