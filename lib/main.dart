import 'dart:io' as io;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

void main() {
  runApp(const PixoraApp());
}

const Color _bg = Color(0xFF0E0E10);
const Color _panel = Color(0xFF1A1A1D);
const Color _accent = Color(0xFF9B7BFF);

class PixoraApp extends StatelessWidget {
  const PixoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pixora Video Editor',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _bg,
        colorScheme: const ColorScheme.dark(
          primary: _accent,
          surface: _panel,
        ),
        useMaterial3: false,
      ),
      home: const EditorHomePage(),
    );
  }
}

class EditorHomePage extends StatefulWidget {
  const EditorHomePage({super.key});

  @override
  State<EditorHomePage> createState() => _EditorHomePageState();
}

class _EditorHomePageState extends State<EditorHomePage> {
  final ImagePicker _picker = ImagePicker();
  VideoPlayerController? _controller;
  bool _loading = false;
  String? _error;

  Future<void> _pickVideo() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final XFile? file = await _picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 15),
      );
      if (file == null) return;

      final next = VideoPlayerController.file(io.File(file.path));
      await next.initialize();
      await _controller?.dispose();
      if (!mounted) {
        await next.dispose();
        return;
      }
      setState(() => _controller = next);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not open this video. Please try another file.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        title: const Text('PIXORA', style: TextStyle(
          fontWeight: FontWeight.w900, letterSpacing: 3, fontSize: 19,
        )),
        actions: [
          TextButton(
            onPressed: controller == null ? null : () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Export tools will be added next.')),
              );
            },
            child: const Text('EXPORT', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            const Text('Create something\namazing.',
              style: TextStyle(fontSize: 31, height: 1.12, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('Your videos, your story.', style: TextStyle(color: Colors.white.withOpacity(.55))),
            const SizedBox(height: 24),
            _ActionTile(
              icon: Icons.video_library_rounded,
              title: 'New video project',
              subtitle: 'Choose a video from your gallery',
              onTap: _loading ? null : _pickVideo,
            ),
            const SizedBox(height: 12),
            _ActionTile(
              icon: Icons.photo_library_rounded,
              title: 'Photo project',
              subtitle: 'Photo editing is coming soon',
              onTap: null,
            ),
            const SizedBox(height: 24),
            const Text('EDITOR PREVIEW', style: TextStyle(
              color: Colors.white54, fontSize: 11, letterSpacing: 1.8, fontWeight: FontWeight.bold,
            )),
            const SizedBox(height: 12),
            Container(
              height: 250,
              decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(22)),
              clipBehavior: Clip.antiAlias,
              child: controller != null && controller.value.isInitialized
                  ? Stack(
                      alignment: Alignment.center,
                      children: [
                        Center(child: AspectRatio(
                          aspectRatio: controller.value.aspectRatio,
                          child: VideoPlayer(controller),
                        )),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black.withOpacity(.55),
                            foregroundColor: Colors.white,
                          ),
                          iconSize: 34,
                          onPressed: () => setState(() {
                            controller.value.isPlaying ? controller.pause() : controller.play();
                          }),
                          icon: Icon(controller.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                        ),
                        Positioned(
                          left: 14, right: 14, bottom: 12,
                          child: VideoProgressIndicator(
                            controller,
                            allowScrubbing: true,
                            colors: const VideoProgressColors(
                              playedColor: _accent,
                              bufferedColor: Colors.white30,
                              backgroundColor: Colors.white12,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.movie_creation_outlined, size: 48, color: _accent),
                        const SizedBox(height: 12),
                        Text(_loading ? 'Opening video…' : 'Your preview appears here',
                          style: const TextStyle(color: Colors.white70)),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(_error!, textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                          ),
                        ],
                      ]),
                    ),
            ),
            if (controller != null && controller.value.isInitialized) ...[
              const SizedBox(height: 18),
              Row(children: [
                const Text('TIMELINE', style: TextStyle(
                  color: Colors.white54, fontSize: 11, letterSpacing: 1.8, fontWeight: FontWeight.bold,
                )),
                const Spacer(),
                Text(_formatDuration(controller.value.duration),
                  style: const TextStyle(color: Colors.white60, fontFeatures: [FontFeature.tabularFigures()])),
              ]),
              const SizedBox(height: 10),
              Container(
                height: 62,
                decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  const SizedBox(width: 14),
                  const Icon(Icons.movie_rounded, color: _accent),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('Video clip', style: TextStyle(fontWeight: FontWeight.w600))),
                  IconButton(
                    tooltip: 'Choose another video',
                    onPressed: _pickVideo,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                  const SizedBox(width: 6),
                ]),
              ),
              const SizedBox(height: 12),
              const Text('This starter currently supports video import, preview and scrubbing. Trim, effects, audio mixing and export will be implemented in later steps.',
                style: TextStyle(color: Colors.white54, height: 1.45, fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }
}

String _formatDuration(Duration duration) {
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Row(children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: _accent.withOpacity(.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: _accent),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ])),
            const Icon(Icons.chevron_right_rounded, color: Colors.white38),
          ]),
        ),
      ),
    );
  }
}
