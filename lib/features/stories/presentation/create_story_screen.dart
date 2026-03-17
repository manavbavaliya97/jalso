import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../auth/data/auth_repository.dart';
import '../data/story_repository.dart';

enum CameraMode { post, story, reel, live }

class CreateStoryScreen extends ConsumerStatefulWidget {
  const CreateStoryScreen({super.key});

  @override
  ConsumerState<CreateStoryScreen> createState() => _CreateStoryScreenState();
}

class _CreateStoryScreenState extends ConsumerState<CreateStoryScreen> {
  File? _pickedImage;
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  int _cameraIndex = 0;
  CameraMode _mode = CameraMode.story;
  bool _isUploading = false;

  // overlay state
  String? _overlayText;
  String? _overlayEmoji;
  String? _selectedSong;

  // optional color filter applied to camera/preview
  ColorFilter? _filter;

  @override
  void initState() {
    super.initState();
    _initCameras();
  }

  Future<void> _initCameras() async {
    // ensure camera permission granted
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      // show a simple alert and return
      if (mounted) {
        showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Permission needed'),
            content: const Text(
              'Camera permission is required to record stories.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        _cameraController = CameraController(
          _cameras[_cameraIndex],
          ResolutionPreset.high,
          enableAudio: false,
        );
        await _cameraController!.initialize();
        if (mounted) setState(() {});
      }
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _cameraController?.dispose();
    _cameraController = CameraController(
      _cameras[_cameraIndex],
      ResolutionPreset.high,
      enableAudio: false,
    );
    await _cameraController!.initialize();
    if (mounted) setState(() {});
  }

  Future<void> _capturePhoto() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    try {
      final file = await _cameraController!.takePicture();
      setState(() {
        _pickedImage = File(file.path);
      });
    } catch (e) {
      debugPrint('Capture error: $e');
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 80);
    if (picked != null) {
      setState(() {
        _pickedImage = File(picked.path);
      });
    }
  }

  Future<void> _uploadStory() async {
    if (_pickedImage == null) return;

    setState(() {
      _isUploading = true;
    });

    try {
      final authRepo = ref.read(authRepositoryProvider);
      final currentUser = authRepo.currentUser;
      if (currentUser == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please sign in to upload a story.')),
          );
        }
        return;
      }

      await ref.read(storyRepositoryProvider).uploadStory(
            uid: currentUser.uid,
            username: currentUser.username.isNotEmpty
                ? currentUser.username
                : currentUser.email.split('@').first,
            profilePhotoUrl: currentUser.profilePhotoUrl,
            imagePath: _pickedImage!.path,
          );

      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Success'),
            content: const Text('Story uploaded successfully.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        if (context.mounted) Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload story: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  // ---------- overlay helpers ----------

  void _addTextOverlay() {
    final controller = TextEditingController(text: _overlayText);
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add text'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(hintText: 'Enter text'),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _overlayText = controller.text.trim().isEmpty
                      ? null
                      : controller.text.trim();
                });
                Navigator.of(context).pop();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _pickEmoji() {
    const emojis = ['😀', '😎', '❤️', '🔥', '🎉'];
    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 16,
            children: emojis.map((e) {
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _overlayEmoji = e;
                  });
                  Navigator.of(context).pop();
                },
                child: Text(e, style: const TextStyle(fontSize: 32)),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  void _pickSong() {
    final songs = ['Song A', 'Song B', 'Song C'];
    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return ListView(
          shrinkWrap: true,
          children: songs.map((s) {
            return ListTile(
              title: Text(s),
              onTap: () {
                setState(() {
                  _selectedSong = s;
                });
                Navigator.of(context).pop();
              },
            );
          }).toList(),
        );
      },
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Widget _buildPreview() {
    if (_pickedImage != null) {
      return Image.file(
        _pickedImage!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      return CameraPreview(_cameraController!);
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.camera_alt,
          size: 100,
          color: Colors.white.withAlpha((0.5 * 0xFF).round()),
        ),
        const SizedBox(height: 16),
        const Text('Camera Output', style: TextStyle(color: Colors.white70)),
      ],
    );
  }

  Widget _buildBottomTabs() {
    Widget tab(String label, CameraMode mode) {
      final selected = _mode == mode;
      return GestureDetector(
        onTap: () => setState(() => _mode = mode),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white54,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    return Container(
      color: Colors.black.withAlpha((0.5 * 0xFF).round()),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          tab('POST', CameraMode.post),
          const SizedBox(width: 24),
          tab('STORY', CameraMode.story),
          const SizedBox(width: 24),
          tab('REEL', CameraMode.reel),
          const SizedBox(width: 24),
          tab('LIVE', CameraMode.live),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // camera preview or picked image with optional filter
            Center(
              child: _filter != null
                  ? ColorFiltered(colorFilter: _filter!, child: _buildPreview())
                  : _buildPreview(),
            ),

            // top controls
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: _isUploading ? null : () => Navigator.pop(context),
                  ),
                  IconButton(
                    icon: const Icon(Icons.flash_off, color: Colors.white),
                    onPressed: () {},
                  ),
                ],
              ),
            ),

            // current mode label
            Positioned(
              top: 60,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  _mode.name.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            // side controls
            Positioned(
              right: 16,
              top: 80,
              child: Column(
                children: [
                  IconButton(
                    icon: const Icon(Icons.text_fields, color: Colors.white),
                    onPressed: _addTextOverlay,
                  ),
                  const SizedBox(height: 16),
                  IconButton(
                    icon: const Icon(Icons.music_note, color: Colors.white),
                    onPressed: _pickSong,
                  ),
                  const SizedBox(height: 16),
                  IconButton(
                    icon: const Icon(
                      Icons.emoji_emotions_outlined,
                      color: Colors.white,
                    ),
                    onPressed: _pickEmoji,
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),

            // bottom controls
            Positioned(
              bottom: 40,
              left: 32,
              right: 32,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: const Icon(Icons.photo_library, color: Colors.white),
                    onPressed: () {
                      _pickImage(ImageSource.gallery);
                    },
                  ),
                  GestureDetector(
                    onTap: () {
                      if (_mode == CameraMode.live) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Live mode not implemented'),
                          ),
                        );
                      } else {
                        _capturePhoto();
                      }
                    },
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                      ),
                      child: Container(
                        margin: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                  if (_pickedImage != null)
                    TextButton.icon(
                      onPressed: _isUploading ? null : _uploadStory,
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                      icon: _isUploading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.send_rounded, color: Colors.white),
                      label: Text(
                        _isUploading ? 'Uploading...' : 'Upload',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  else
                    IconButton(
                      icon: const Icon(
                        Icons.flip_camera_ios,
                        color: Colors.white,
                        size: 32,
                      ),
                      onPressed: _switchCamera,
                    ),
                ],
              ),
            ),

            // bottom tabs
            Positioned(bottom: 0, left: 0, right: 0, child: _buildBottomTabs()),

            // overlay elements
            if (_overlayText != null)
              Center(
                child: Text(
                  _overlayText!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            if (_overlayEmoji != null)
              Center(
                child: Text(
                  _overlayEmoji!,
                  style: const TextStyle(fontSize: 48),
                ),
              ),
            if (_selectedSong != null)
              Positioned(
                bottom: 120,
                left: 16,
                child: Row(
                  children: [
                    const Icon(Icons.music_note, color: Colors.white, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      _selectedSong!,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
