import 'dart:io';

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';

class ExportSettings {
  const ExportSettings({
    required this.inputPath,
    required this.outputPath,
    required this.startSeconds,
    required this.endSeconds,
    required this.speed,
    required this.musicVolume,
    required this.aspectRatio,
    required this.filter,
    required this.overlayText,
    this.musicPath,
  });

  final String inputPath, outputPath, aspectRatio, filter, overlayText;
  final double startSeconds, endSeconds, speed, musicVolume;
  final String? musicPath;
}

class VideoExportService {
  Future<String> export(ExportSettings s) async {
    if (!await File(s.inputPath).exists()) {
      throw Exception('The selected video file is no longer available.');
    }
    if (s.endSeconds <= s.startSeconds) throw Exception('Choose a valid trim range.');

    final size = _dimensions(s.aspectRatio);
    final filters = <String>[
      'setpts=PTS/${s.speed.toStringAsFixed(3)}',
      if (size != null)
        'scale=${size.$1}:${size.$2}:force_original_aspect_ratio=decrease,'
        'pad=${size.$1}:${size.$2}:(ow-iw)/2:(oh-ih)/2:black',
      if (s.filter == 'Warm') 'eq=saturation=1.18:contrast=1.05:gamma=1.02',
      if (s.filter == 'Cool') 'colorbalance=rs=-0.04:bs=0.08',
      if (s.filter == 'B&W') 'hue=s=0',
      if (s.filter == 'Vivid') 'eq=saturation=1.45:contrast=1.12',
      if (s.filter == 'Fade') 'eq=contrast=0.88:brightness=0.04:saturation=0.82',
      if (s.overlayText.trim().isNotEmpty)
        "drawtext=text='${_escapeDrawText(s.overlayText.trim())}':"
        'fontcolor=white:fontsize=42:borderw=3:bordercolor=black@0.65:'
        'x=(w-text_w)/2:y=h-text_h-80',
    ];

    final args = <String>[
      '-y', '-ss', s.startSeconds.toStringAsFixed(3),
      '-t', (s.endSeconds - s.startSeconds).toStringAsFixed(3),
      '-i', _quote(s.inputPath),
    ];
    if (s.musicPath != null) {
      args.addAll(['-stream_loop', '-1', '-i', _quote(s.musicPath!)]);
      args.addAll([
        '-vf', _quote(filters.join(',')), '-map', '0:v:0', '-map', '1:a:0',
        '-af', _quote('volume=${s.musicVolume.toStringAsFixed(2)}'), '-shortest',
      ]);
    } else {
      args.addAll(['-vf', _quote(filters.join(',')), '-map', '0:v:0', '-map', '0:a?']);
      if (s.speed != 1.0) args.addAll(['-af', _quote('atempo=${s.speed.clamp(.5, 2.0).toStringAsFixed(2)}')]);
    }
    args.addAll([
      '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '23',
      '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '192k',
      '-movflags', '+faststart', _quote(s.outputPath),
    ]);

    final session = await FFmpegKit.execute(args.join(' '));
    final code = await session.getReturnCode();
    if (ReturnCode.isSuccess(code)) return s.outputPath;
    final logs = await session.getOutput();
    throw Exception(logs == null || logs.isEmpty
        ? 'Export failed. This video format may not be supported.'
        : logs.split('\n').where((x) => x.trim().isNotEmpty).take(5).join('\n'));
  }

  (int, int)? _dimensions(String ratio) {
    switch (ratio) {
      case '9:16': return (1080, 1920);
      case '16:9': return (1920, 1080);
      case '1:1': return (1080, 1080);
      case '4:5': return (1080, 1350);
      default: return null;
    }
  }

  String _quote(String value) => '"' + value.replaceAll('"', r'\"') + '"';

  String _escapeDrawText(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll(':', r'\:')
      .replaceAll("'", r"\'")
      .replaceAll('%', r'\%')
      .replaceAll(',', r'\,')
      .replaceAll('[', r'\[')
      .replaceAll(']', r'\]');
}
