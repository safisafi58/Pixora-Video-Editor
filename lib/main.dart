import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import 'services/video_export_service.dart';

void main() => runApp(const PixoraApp());

const Color bg = Color(0xFF0D0D10);
const Color panel = Color(0xFF19191F);
const Color accent = Color(0xFF9B7BFF);
const Color muted = Color(0xFF92919D);

class PixoraApp extends StatelessWidget {
  const PixoraApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Pixora Video Editor',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: accent, surface: panel),
      useMaterial3: false,
      sliderTheme: const SliderThemeData(activeTrackColor: accent, thumbColor: Colors.white),
    ),
    home: const PixoraHome(),
  );
}

class PixoraHome extends StatefulWidget {
  const PixoraHome({super.key});
  @override
  State<PixoraHome> createState() => _PixoraHomeState();
}

class _PixoraHomeState extends State<PixoraHome> {
  final _picker = ImagePicker();
  final _exporter = VideoExportService();
  final _text = TextEditingController();
  VideoPlayerController? _video;
  String? _videoPath, _musicPath, _musicName, _notice;
  String _ratio = 'Original', _filter = 'None';
  double _start = 0, _end = 1, _speed = 1, _musicVolume = .8;
  bool _busy = false;

  double get duration => (((_video?.value.duration.inMilliseconds ?? 1000) / 1000).clamp(1, 86400)).toDouble();

  @override
  void dispose() {
    _video?.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    final picked = await _picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 30));
    if (picked == null || !mounted) return;
    setState(() { _busy = true; _notice = 'Opening video…'; });
    try {
      final next = VideoPlayerController.file(File(picked.path));
      await next.initialize();
      await _video?.dispose();
      if (!mounted) { await next.dispose(); return; }
      next.addListener(() { if (mounted) setState(() {}); });
      setState(() {
        _video = next; _videoPath = picked.path;
        _start = 0; _end = next.value.duration.inMilliseconds / 1000;
        _ratio = 'Original'; _busy = false; _notice = null;
      });
    } catch (_) {
      if (mounted) setState(() { _busy = false; _notice = 'Could not open this video. Try another file.'; });
    }
  }

  Future<void> _pickMusic() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (result == null || result.files.single.path == null) return;
    setState(() { _musicPath = result.files.single.path; _musicName = result.files.single.name; });
  }

  Future<void> _play() async {
    final v = _video;
    if (v == null) return;
    if (v.value.isPlaying) {
      await v.pause();
    } else {
      final pos = v.value.position.inMilliseconds / 1000;
      if (pos < _start || pos >= _end) await v.seekTo(Duration(milliseconds: (_start * 1000).round()));
      await v.play();
    }
    if (mounted) setState(() {});
  }

  Future<void> _split() async {
    final v = _video;
    if (v == null) return;
    final point = v.value.position.inMilliseconds / 1000;
    if (point <= _start + .4 || point >= _end - .4) {
      _snack('Move the playhead inside the clip to set a split point.');
      return;
    }
    setState(() { _end = point; _notice = 'Split point set at ' + _clock(point) + '. Export this part, then reselect the source for the second part.'; });
  }

  Future<void> _export() async {
    final source = _videoPath;
    if (source == null || _busy) return;
    if (_end - _start < .4) { _snack('A clip must be at least 0.4 seconds long.'); return; }
    setState(() { _busy = true; _notice = 'Rendering your video…'; });
    try {
      final dir = await getApplicationDocumentsDirectory();
      final output = dir.path + '/Pixora_' + DateTime.now().millisecondsSinceEpoch.toString() + '.mp4';
      final result = await _exporter.export(ExportSettings(
        inputPath: source, outputPath: output,
        startSeconds: _start, endSeconds: _end, speed: _speed,
        musicVolume: _musicVolume, aspectRatio: _ratio, filter: _filter,
        overlayText: _text.text, musicPath: _musicPath,
      ));
      if (!mounted) return;
      setState(() { _busy = false; _notice = 'Export complete — ready to share.'; });
      await Share.shareXFiles([XFile(result)], text: 'Created with Pixora');
    } catch (e) {
      if (!mounted) return;
      setState(() { _busy = false; _notice = 'Export failed.'; });
      _snack(e.toString().replaceFirst('Exception: ', ''), long: true);
    }
  }

  void _snack(String message, {bool long = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message), duration: Duration(seconds: long ? 7 : 3), backgroundColor: panel,
    ));
  }

  String _clock(double value) {
    final sec = value.floor();
    return (sec ~/ 60).toString().padLeft(2, '0') + ':' + (sec % 60).toString().padLeft(2, '0');
  }

  @override
  Widget build(BuildContext context) {
    final v = _video;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: bg, elevation: 0,
        title: const Text('PIXORA', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 3)),
        actions: [TextButton(onPressed: v == null || _busy ? null : _export,
          child: const Text('EXPORT', style: TextStyle(fontWeight: FontWeight.w900))), const SizedBox(width: 8)],
      ),
      body: SafeArea(child: v == null ? _home() : _editor(v)),
    );
  }

  Widget _home() => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('Make every\nmoment cinematic.', style: TextStyle(fontSize: 32, height: 1.12, fontWeight: FontWeight.w900)),
    const SizedBox(height: 10),
    const Text('A creative video studio in your pocket.', style: TextStyle(color: muted)),
    const SizedBox(height: 28),
    _homeTile(Icons.video_library_rounded, 'New video project', 'Choose a video from your gallery', _pickVideo),
    const SizedBox(height: 14),
    _homeTile(Icons.movie_creation_outlined, 'Start editing', 'Trim, soundtrack, filters, speed and titles', _pickVideo),
    const SizedBox(height: 28),
    Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(20)),
      child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('PIXORA STUDIO', style: TextStyle(color: accent, letterSpacing: 2, fontWeight: FontWeight.bold)),
        SizedBox(height: 10),
        Text('Trim • Music • Filters • Speed • Text • Export', style: TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.bold)),
        SizedBox(height: 6),
        Text('Video processing runs on your device.', style: TextStyle(color: muted, fontSize: 12)),
      ])),
    if (_notice != null) Padding(padding: const EdgeInsets.only(top: 14), child: Text(_notice!, style: const TextStyle(color: muted))),
  ]);

  Widget _homeTile(IconData icon, String title, String subtitle, VoidCallback action) => Material(
    color: panel, borderRadius: BorderRadius.circular(18),
    child: InkWell(onTap: _busy ? null : action, borderRadius: BorderRadius.circular(18),
      child: Padding(padding: const EdgeInsets.all(18), child: Row(children: [
        Container(width: 50, height: 50, decoration: BoxDecoration(color: accent.withOpacity(.16), borderRadius: BorderRadius.circular(15)),
          child: Icon(icon, color: accent)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 4), Text(subtitle, style: const TextStyle(color: muted, fontSize: 12)),
        ])),
        const Icon(Icons.chevron_right_rounded, color: Colors.white38),
      ]))),
  );

  Widget _editor(VideoPlayerController v) {
    final now = (v.value.position.inMilliseconds / 1000).clamp(0.0, duration).toDouble();
    return ListView(padding: const EdgeInsets.fromLTRB(14, 4, 14, 28), children: [
      Row(children: [
        IconButton(onPressed: () async {
          await v.pause(); await v.dispose();
          setState(() { _video = null; _videoPath = null; _musicPath = null; _musicName = null; _notice = null; });
        }, icon: const Icon(Icons.arrow_back_rounded)),
        const Spacer(),
        TextButton.icon(onPressed: _pickVideo, icon: const Icon(Icons.add, size: 18), label: const Text('Replace video')),
      ]),
      Container(height: 250, decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias, child: Stack(alignment: Alignment.center, children: [
          Center(child: AspectRatio(aspectRatio: v.value.aspectRatio > 0 ? v.value.aspectRatio : 16 / 9, child: VideoPlayer(v))),
          if (_text.text.isNotEmpty) Positioned(bottom: 20, child: IgnorePointer(child: Text(_text.text,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20,
              shadows: [Shadow(color: Colors.black, blurRadius: 6)])))),
          IconButton.filled(onPressed: _play, iconSize: 36,
            style: IconButton.styleFrom(backgroundColor: Colors.black54),
            icon: Icon(v.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded)),
        ])),
      const SizedBox(height: 8),
      Row(children: [Text(_clock(now)), const Spacer(), Text(_clock(duration), style: const TextStyle(color: muted))]),
      Slider(value: now, min: 0, max: duration, onChanged: (x) => v.seekTo(Duration(milliseconds: (x * 1000).round()))),
      _heading('TRIM & SPLIT', Icons.content_cut_rounded),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Text('IN  ' + _clock(_start), style: const TextStyle(color: accent, fontWeight: FontWeight.bold)),
          const Spacer(), Text('OUT  ' + _clock(_end), style: const TextStyle(color: accent, fontWeight: FontWeight.bold))]),
        RangeSlider(min: 0, max: duration,
          values: RangeValues(_start.clamp(0, duration).toDouble(), _end.clamp(0, duration).toDouble()),
          onChanged: (r) { if (r.end - r.start >= .4) setState(() { _start = r.start; _end = r.end; }); }),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: () => v.seekTo(Duration(milliseconds: (_start * 1000).round())), child: const Text('Go to IN'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(onPressed: _split, icon: const Icon(Icons.call_split_rounded), label: const Text('Split here'))),
        ]),
      ])),
      _heading('MUSIC TRACK', Icons.music_note_rounded),
      _card(Column(children: [
        Row(children: [const Icon(Icons.graphic_eq_rounded, color: accent), const SizedBox(width: 8),
          Expanded(child: Text(_musicName ?? 'No soundtrack selected', maxLines: 1, overflow: TextOverflow.ellipsis)),
          TextButton(onPressed: _pickMusic, child: Text(_musicPath == null ? 'ADD' : 'CHANGE'))]),
        if (_musicPath != null) ...[
          Row(children: [const Text('Music volume', style: TextStyle(color: muted)), const Spacer(), Text((_musicVolume * 100).round().toString() + '%')]),
          Slider(value: _musicVolume, onChanged: (x) => setState(() => _musicVolume = x)),
          Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => setState(() { _musicPath = null; _musicName = null; }), child: const Text('Remove music'))),
        ],
      ])),
      _heading('PLAYBACK SPEED', Icons.speed_rounded),
      _card(Column(children: [
        Row(children: [const Text('Speed', style: TextStyle(color: muted)), const Spacer(), Text(_speed.toStringAsFixed(2) + '×', style: const TextStyle(color: accent, fontWeight: FontWeight.bold))]),
        Slider(value: _speed, min: .5, max: 2, divisions: 15, onChanged: (x) => setState(() => _speed = x)),
        const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('0.5×', style: TextStyle(color: muted, fontSize: 11)), Text('1×', style: TextStyle(color: muted, fontSize: 11)), Text('2×', style: TextStyle(color: muted, fontSize: 11)),
        ]),
      ])),
      _heading('CANVAS RATIO', Icons.crop_rounded),
      _card(Wrap(spacing: 8, children: [
        for (final x in ['Original', '9:16', '16:9', '1:1', '4:5'])
          ChoiceChip(label: Text(x), selected: _ratio == x, selectedColor: accent.withOpacity(.3),
            onSelected: (_) => setState(() => _ratio = x)),
      ])),
      _heading('FILTERS', Icons.auto_awesome_rounded),
      _card(Wrap(spacing: 8, runSpacing: 6, children: [
        for (final x in ['None', 'Warm', 'Cool', 'B&W', 'Vivid', 'Fade'])
          ChoiceChip(label: Text(x), selected: _filter == x, selectedColor: accent.withOpacity(.3),
            onSelected: (_) => setState(() => _filter = x)),
      ])),
      _heading('TEXT OVERLAY', Icons.title_rounded),
      _card(TextField(controller: _text, maxLength: 60, decoration: const InputDecoration(
        hintText: 'Write a title for your video', border: InputBorder.none, counterStyle: TextStyle(color: muted)),
        onChanged: (_) => setState(() {}))),
      const SizedBox(height: 20),
      if (_busy) const Padding(padding: EdgeInsets.only(bottom: 12), child: LinearProgressIndicator(color: accent)),
      if (_notice != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_notice!, style: const TextStyle(color: muted))),
      SizedBox(height: 54, child: ElevatedButton.icon(
        onPressed: _busy ? null : _export,
        style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
        icon: const Icon(Icons.file_upload_rounded),
        label: const Text('EXPORT VIDEO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
      )),
      const SizedBox(height: 12),
      const Text('Export creates an MP4 file and opens the Android share menu.',
        textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 11)),
    ]);
  }

  Widget _heading(String label, IconData icon) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
    child: Row(children: [Icon(icon, color: accent, size: 17), const SizedBox(width: 8),
      Text(label, style: const TextStyle(color: muted, fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.w900))]),
  );

  Widget _card(Widget child) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.white.withOpacity(.04))),
    child: child,
  );
}
