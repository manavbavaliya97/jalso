import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/story_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/data/auth_repository.dart';
import '../data/story_repository.dart';
import 'create_story_screen.dart';
import 'story_view_screen.dart';

class StoryBar extends ConsumerWidget {
  const StoryBar({super.key});

  /// Groups stories by uid; each user's list is newest first.
  static Map<String, List<StoryModel>> _groupStoriesByUser(
      List<StoryModel> stories) {
    final map = <String, List<StoryModel>>{};
    for (final s in stories) {
      map.putIfAbsent(s.uid, () => []).add(s);
    }
    for (final list in map.values) {
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return map;
  }

  /// Order of uids by latest story (newest first). Excludes current user so "Your Story" is separate.
  static List<String> _userOrder(
    Map<String, List<StoryModel>> grouped,
    String? currentUid,
  ) {
    final uids = grouped.keys.where((uid) => uid != currentUid).toList();
    uids.sort((a, b) {
      final aTime = grouped[a]!.first.createdAt;
      final bTime = grouped[b]!.first.createdAt;
      return bTime.compareTo(aTime);
    });
    return uids;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(authRepositoryProvider).currentUser;
    final storiesAsync = ref.watch(storiesStreamProvider);

    return Container(
      height: 110,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: storiesAsync.when(
        data: (allStories) {
          final grouped = _groupStoriesByUser(allStories);
          final userOrder = _userOrder(grouped, currentUser?.uid);
          final itemCount = 1 + userOrder.length; // "Your Story" + others

          return ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            itemCount: itemCount,
            itemBuilder: (context, index) {
              final isMe = index == 0;
              if (isMe) {
                return _StoryCircle(
                  isMe: true,
                  label: 'Your Story',
                  profilePhotoUrl: currentUser?.profilePhotoUrl ?? '',
                  username: currentUser?.username ?? '',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CreateStoryScreen(),
                      ),
                    );
                  },
                );
              }

              final uid = userOrder[index - 1];
              final userStories = grouped[uid]!;
              final first = userStories.first;

              return _StoryCircle(
                isMe: false,
                label: first.username,
                profilePhotoUrl: first.profilePhotoUrl,
                username: first.username,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => StoryViewScreen(
                        stories: userStories,
                        username: first.username,
                        profilePhotoUrl: first.profilePhotoUrl,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text('Stories unavailable', style: TextStyle(color: Colors.grey.shade600)),
          ),
        ),
      ),
    );
  }
}

class _StoryCircle extends StatelessWidget {
  final bool isMe;
  final String label;
  final String profilePhotoUrl;
  final String username;
  final VoidCallback onTap;

  const _StoryCircle({
    required this.isMe,
    required this.label,
    required this.profilePhotoUrl,
    required this.username,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.0),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                if (!isMe)
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [
                          Colors.purple,
                          AppTheme.primaryColor,
                          Colors.yellow,
                        ],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                    ),
                  ),
                Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.primaryColor.withAlpha((0.2 * 0xFF).round()),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: ClipOval(
                    child: profilePhotoUrl.isNotEmpty
                        ? Image.network(
                            profilePhotoUrl,
                            width: 66,
                            height: 66,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.person,
                              color: AppTheme.primaryColor,
                              size: 32,
                            ),
                          )
                        : Icon(
                            Icons.person,
                            color: AppTheme.primaryColor,
                            size: 32,
                          ),
                  ),
                ),
                if (isMe)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 72,
              child: Text(
                label,
                style: const TextStyle(fontSize: 12),
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
