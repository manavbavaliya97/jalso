import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../chat/presentation/chat_list_screen.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../stories/presentation/story_bar.dart';
import '../data/post_repository.dart';
import 'widgets/post_card.dart';

// StreamProvider to watch posts in real-time
final feedPostsProvider = StreamProvider((ref) {
  return ref.watch(postRepositoryProvider).getPosts();
});

class FeedScreen extends ConsumerWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsAsyncValue = ref.watch(feedPostsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'જલ્સો',
          style: TextStyle(
            fontFamily: 'Cursive',
            fontSize: 28,
            color: AppTheme.primaryColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const NotificationsScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.send_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ChatListScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          // Riverpod automatically handles stream refreshes when invalidated,
          // or the user can just enjoy the fast snapshot updates.
          ref.invalidate(feedPostsProvider);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(child: StoryBar()),

            postsAsyncValue.when(
              data: (posts) {
                // least one post when the list is empty so the UI doesn’t sit on
                if (posts.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.photo_library_outlined, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          Text(
                            'No posts yet',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 18),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Share a photo from the Post tab',
                            style: TextStyle(color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    return PostCard(post: posts[index]);
                  }, childCount: posts.length),
                );
              },
              loading: () => SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator(color: AppTheme.primaryColor)),
              ),
              error: (error, stack) => SliverFillRemaining(
                child: Center(child: Text("Error loading feed: $error")),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
