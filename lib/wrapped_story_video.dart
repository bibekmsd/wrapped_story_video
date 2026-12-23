/// Video slides for `wrapped_story`, played with `video_player`.
///
/// Pass [VideoPlayerWrappedAdapter] to `WrappedStoryView.videoAdapter`, then
/// use `WrappedSlide.video`, `WrappedBackground.video` or `WrappedVideo`.
library;

export 'src/video_player_wrapped_adapter.dart'
    show
        VideoPlayerControllerFactory,
        VideoPlayerWrappedAdapter,
        VideoPlayerWrappedController;
