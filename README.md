# Pixora Video Editor

Pixora is a Flutter/Dart video editing app with an on-device FFmpeg export pipeline.

## Editing tools

- Import a video from the device gallery and preview / scrub it.
- Trim using IN and OUT handles (minimum export duration: 0.4 seconds).
- Set a split point at the current playhead.
- Add a music file and control its volume.
- Change export speed from 0.5x to 2x.
- Export in Original, 9:16, 16:9, 1:1 and 4:5 canvas formats.
- Apply None, Warm, Cool, B&W, Vivid and Fade color treatments.
- Add a centered text title overlay.
- Render an MP4 locally and open the Android share sheet.

## Build an Android APK

1. Open the **Actions** tab.
2. Select **Pixora Android APK**.
3. Press **Run workflow**.
4. Download **Pixora-Video-Editor-ARM64** from the completed run's Artifacts section.

The workflow is manual-only. It generates the Android host project temporarily on the GitHub runner, builds the APK, and does not commit generated Android/Kotlin files to this repository. The tracked app source remains Flutter/Dart.

## Technical notes

- Minimum Dart SDK: 3.3.
- Android minimum API: 24, subject to native plugin requirements.
- FFmpeg is bundled through `ffmpeg_kit_flutter_new` for local rendering.
- The selected FFmpeg package is the Full GPL variant. Review its GPL license obligations before distributing a closed-source or Play Store build.

## Current limitations

- Split sets the first segment's OUT point. It does not yet create a multi-clip timeline or automatically export both segments.
- Selecting a soundtrack replaces the source audio; independent audio mixing is not yet exposed.
- Text is a centered title. Draggable placement, font selection, stickers, transitions, and multi-clip editing are not included yet.
- Export progress is shown as an indeterminate indicator.
