# wrapped_story_video

[![pub package](https://img.shields.io/pub/v/wrapped_story_video.svg)](https://pub.dev/packages/wrapped_story_video)
[![pub points](https://img.shields.io/pub/points/wrapped_story_video)](https://pub.dev/packages/wrapped_story_video/score)
[![CI](https://github.com/bibekmsd/wrapped_story_video/actions/workflows/ci.yml/badge.svg)](https://github.com/bibekmsd/wrapped_story_video/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Video slides for [`wrapped_story`](https://pub.dev/packages/wrapped_story),
the Spotify Wrapped-style year in review and Instagram stories package for
Flutter. Plays network, asset and file videos with
[`video_player`](https://pub.dev/packages/video_player), in step with the
story.

This is a separate package so the core stays dependency-free: only apps
that show video pull in `video_player`.

## Install

```sh
flutter pub add wrapped_story wrapped_story_video
```

Follow `video_player`'s
[platform setup](https://pub.dev/packages/video_player#setup) (for example,
network access on macOS and Android).

## Usage

```dart
import 'package:wrapped_story/wrapped_story.dart';
import 'package:wrapped_story_video/wrapped_story_video.dart';

WrappedStoryView(
  videoAdapter: const VideoPlayerWrappedAdapter(),
  slides: [
    WrappedSlide.video(
      id: 'best-moment',
      title: 'Your best moment',
      video: const WrappedVideoSource.network(
        'https://example.com/moment.mp4',
      ),
      builder: (context, slide) => RevealWordByWord(
        'The day it | all clicked',
        style: WrappedTheme.of(context).headingStyle(40),
      ),
    ),
  ],
)
```

With the adapter in place, every video in the story:

- plays while its slide is current, and pauses when the viewer holds the
  screen, opens the overview grid or leaves the app;
- follows the footer's mute button;
- holds the progress bar while it loads or buffers;
- sets the slide's length with `WrappedDuration.matchVideo()` (the default
  for `WrappedSlide.video`);
- is silenced and released as soon as its slide leaves.

Videos work as backgrounds (`WrappedBackground.video`) and anywhere inside a
slide (`WrappedVideo`), for example a looping sticker next to your text:

```dart
const SizedBox(
  width: 200,
  height: 260,
  child: WrappedVideo(
    source: WrappedVideoSource.asset('assets/loop.mp4', looping: true),
    holdsProgress: false,
  ),
)
```

## Options

```dart
VideoPlayerWrappedAdapter(
  // Keep a soundtrack playing under the video.
  options: VideoPlayerOptions(mixWithOthers: true),
  // Give up on a video that has not loaded after 20 s (the default), so
  // the slide shows its errorBuilder instead of holding the story.
  initializeTimeout: const Duration(seconds: 20),
)
```

Pass `factory` to create the `VideoPlayerController` yourself, for example
to add closed captions.

## Platforms

| Source | Android | iOS | macOS | Web | Windows, Linux |
| --- | :-: | :-: | :-: | :-: | :-: |
| `WrappedVideoSource.network` | ✅ | ✅ | ✅ | ✅ | with a `video_player` implementation |
| `WrappedVideoSource.asset` | ✅ | ✅ | ✅ | ✅ | with a `video_player` implementation |
| `WrappedVideoSource.file` | ✅ | ✅ | ✅ | ❌ | with a `video_player` implementation |

File videos need `dart:io`, which is only imported where it exists, so the
package compiles for the web and Wasm. There a file source reports an error
and the slide shows its `errorBuilder`.

Capturing a slide with `captureCurrentSlide()` includes video frames where
the platform allows reading them back.

## Other players

The adapter is about 200 lines on top of two small interfaces from the core,
`WrappedVideoAdapter` and `WrappedVideoController`. To use `media_kit` or
another player, implement those instead; see
[this adapter's source](https://github.com/bibekmsd/wrapped_story_video/blob/main/lib/src/video_player_wrapped_adapter.dart).

## License

MIT. See [LICENSE](LICENSE). Issues and pull requests are welcome on
[GitHub](https://github.com/bibekmsd/wrapped_story_video/issues).
