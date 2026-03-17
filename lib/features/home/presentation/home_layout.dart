import 'package:flutter/material.dart';

import '../../feed/presentation/feed_screen.dart';
import '../../post/presentation/create_post_screen.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../reels/presentation/reels_screen.dart';
import '../../search/presentation/search_screen.dart';

class HomeLayout extends StatefulWidget {
  const HomeLayout({super.key});

  @override
  State<HomeLayout> createState() => _HomeLayoutState();
}

class _HomeLayoutState extends State<HomeLayout> {
  int _currentIndex = 0;

  // We keep a cached reference to the reels screen so it's only built when
  // the user actually navigates there.  Building the widget initializes the
  // video players that currently contain audio, which is why birds could be
  // heard on the home tab.  A lazy instantiation prevents that noise.
  Widget? _reelsScreen;

  Widget _screenForIndex(int index) {
    switch (index) {
      case 0:
        return const FeedScreen();
      case 1:
        return const SearchScreen();
      case 2:
        return const CreatePostScreen();
      case 3:
        // only include the reels widget in the tree when it's the active tab
        // (or about to become active via lazy init). this allows the stateful
        // video controllers inside ReelsScreen to be disposed when the user
        // navigates away, which in turn stops any sound from playing in the
        // background.
        if (_currentIndex == 3) {
          return _reelsScreen ??= const ReelsScreen();
        }
        return const SizedBox();
      case 4:
        return const ProfileScreen();
      default:
        return const SizedBox();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: List.generate(5, _screenForIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == 2) {
            // For creating post we could push a new route instead of changing tab
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const CreatePostScreen()),
            );
            return;
          }
          setState(() {
            // if we're leaving the reels tab, clear the cached widget so it
            // will be disposed and re-created next time the user visits it.
            if (_currentIndex == 3 && index != 3) {
              _reelsScreen = null;
            }
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search_outlined),
            activeIcon: Icon(Icons.search),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_box_outlined),
            activeIcon: Icon(Icons.add_box),
            label: 'Post',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.video_collection_outlined),
            activeIcon: Icon(Icons.video_collection),
            label: 'Reels',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
