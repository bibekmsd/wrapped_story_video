## 0.1.0

* First release.
* `VideoPlayerWrappedAdapter`: plays `WrappedVideoSource` network, asset
  and file videos with `video_player` inside `wrapped_story` stories.
  Plays, pauses, mutes and reports buffering and length in step with the
  story, so `WrappedDuration.matchVideo()` and buffering-aware progress
  work.
* An `initializeTimeout` so a video that never loads shows its
  `errorBuilder` instead of holding the story.
* Device files load through `dart:io` only where it exists; on the web and
  Wasm a file source reports an error instead of failing to compile.
