import 'dart:io';

import 'package:video_player/video_player.dart';

/// Creates a player for the file at [path]. Used where `dart:io` exists.
VideoPlayerController fileController(
  String path, {
  VideoPlayerOptions? options,
}) => VideoPlayerController.file(File(path), videoPlayerOptions: options);
