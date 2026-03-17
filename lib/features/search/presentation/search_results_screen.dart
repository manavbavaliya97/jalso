import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/user_model.dart';
import '../../auth/data/auth_repository.dart';
import '../../feed/presentation/feed_screen.dart';
import '../../feed/presentation/widgets/post_card.dart';

class SearchResultsScreen extends ConsumerWidget {
  final String query;

  const SearchResultsScreen({super.key, required this.query});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsAsync = ref.watch(feedPostsProvider);
    final usersAsync = ref.watch(usersStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Search: $query'),
      ),
      body: postsAsync.when(
        data: (allPosts) {
          final q = query.toLowerCase();
          final posts = allPosts.where((p) {
            return p.description.toLowerCase().contains(q) ||
                p.username.toLowerCase().contains(q);
          }).toList();

          return usersAsync.when(
            data: (allUsers) {
              final users = allUsers.where((u) {
                return u.username.toLowerCase().contains(q) ||
                    u.email.toLowerCase().contains(q);
              }).toList();

              if (posts.isEmpty && users.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 16),
                      Text(
                        'No results for "$query"',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                );
              }

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (users.isNotEmpty) ...[
                    Text(
                      'Accounts',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    ...users.map((u) => _UserTile(user: u)),
                    const SizedBox(height: 24),
                  ],
                  if (posts.isNotEmpty) ...[
                    Text(
                      'Posts',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    ...posts.map((p) => PostCard(post: p)),
                  ],
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  final UserModel user;

  const _UserTile({required this.user});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundImage: user.profilePhotoUrl.isNotEmpty
            ? NetworkImage(user.profilePhotoUrl)
            : null,
        child: user.profilePhotoUrl.isEmpty
            ? Text(user.username.isNotEmpty ? user.username[0].toUpperCase() : '?')
            : null,
      ),
      title: Text(user.username),
      subtitle: Text(user.email),
    );
  }
}
