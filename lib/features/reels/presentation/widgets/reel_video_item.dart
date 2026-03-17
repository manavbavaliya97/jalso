import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/models/reel_model.dart';
import '../../../../core/theme/app_theme.dart';

class ReelVideoItem extends StatefulWidget {
  final ReelModel reel;

  const ReelVideoItem({super.key, required this.reel});

  @override
  State<ReelVideoItem> createState() => _ReelVideoItemState();
}

class _ReelVideoItemState extends State<ReelVideoItem> {
  late VideoPlayerController _controller;
  bool _isPlaying = true;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.reel.videoUrl))
      ..initialize().then((_) {
        if (mounted) {
          _controller.setLooping(true);
          _controller.play();
          setState(() {});
        }
      }).catchError((_) {
        if (mounted) setState(() {});
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause();
        _isPlaying = false;
      } else {
        _controller.play();
        _isPlaying = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _togglePlayPause,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_controller.value.isInitialized)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _controller.value.size.width,
                height: _controller.value.size.height,
                child: VideoPlayer(_controller),
              ),
            )
          else
            Container(
              color: Colors.black,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white54),
              ),
            ),
          if (!_isPlaying)
            Container(
              color: Colors.black26,
              child: const Center(
                child: Icon(Icons.play_arrow, size: 80, color: Colors.white54),
              ),
            ),
          Positioned(
            right: 16,
            bottom: 100,
            child: Column(
              children: [
                _buildActionColumn(
                  Icons.favorite,
                  widget.reel.likes.length.toString(),
                  color: Colors.white,
                ),
                const SizedBox(height: 20),
                _buildActionColumn(Icons.chat_bubble, widget.reel.commentCount.toString(), color: Colors.white),
                const SizedBox(height: 20),
                _buildActionColumn(
                  Icons.share,
                  'Share',
                  color: Colors.white,
                  onTap: () {
                    SharePlus.instance.share(
                      ShareParams(text: 'Check out this reel! ${widget.reel.videoUrl}'),
                    );
                  },
                ),
                const SizedBox(height: 20),
                _buildActionColumn(Icons.more_vert, '', color: Colors.white),
              ],
            ),
          ),
          Positioned(
            left: 16,
            bottom: 40,
            right: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppTheme.primaryColor,
                      backgroundImage: widget.reel.profilePhotoUrl.isNotEmpty
                          ? NetworkImage(widget.reel.profilePhotoUrl)
                          : null,
                      child: widget.reel.profilePhotoUrl.isEmpty
                          ? Text(
                              widget.reel.username.isNotEmpty ? widget.reel.username[0].toUpperCase() : '?',
                              style: const TextStyle(color: Colors.white),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      widget.reel.username,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                if (widget.reel.caption.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    widget.reel.caption,
                    style: const TextStyle(color: Colors.white),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionColumn(
    IconData icon,
    String label, {
    Color color = Colors.white,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: color, size: 35),
          if (label.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}
