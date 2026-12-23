import 'package:video_player/video_player.dart';

/// Device files are not available on the web; the story shows the video's
/// `errorBuilder` instead.
VideoPlayerController fileController(
  String path, {
  VideoPlayerOptions? options,
}) => throw UnsupportedError(
  'File videos are not supported on this platform. Use a network or asset '
  'source on the web.',
);
