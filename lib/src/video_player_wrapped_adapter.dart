import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';
import 'package:wrapped_story/wrapped_story.dart';

import 'file_source_stub.dart' if (dart.library.io) 'file_source_io.dart';

/// Creates the `video_player` controller for a source. Replace it in tests,
/// or to add options this adapter does not expose.
typedef VideoPlayerControllerFactory =
    VideoPlayerController Function(
      WrappedVideoSource source,
      VideoPlayerOptions? options,
    );

/// Plays `wrapped_story` videos with
/// [`video_player`](https://pub.dev/packages/video_player).
///
/// ```dart
/// WrappedStoryView(
///   videoAdapter: const VideoPlayerWrappedAdapter(),
///   slides: [
///     WrappedSlide.video(
///       id: 'clip',
///       video: WrappedVideoSource.network('https://example.com/a.mp4'),
///     ),
///   ],
/// )
/// ```
///
/// Network, asset and file sources are supported. File sources need
/// `dart:io`, so on the web and Wasm they report an error and the slide shows
/// its `errorBuilder` (or the glow).
///
/// The story drives everything else: it plays the video while its slide is
/// current, pauses it on hold, mutes it, waits while it buffers and releases
/// it when the slide leaves.
class VideoPlayerWrappedAdapter extends WrappedVideoAdapter {
  /// Creates the adapter.
  const VideoPlayerWrappedAdapter({
    this.options,
    this.initializeTimeout = const Duration(seconds: 20),
    this.factory,
  });

  /// Passed to every `VideoPlayerController`, for example
  /// `VideoPlayerOptions(mixWithOthers: true)` so a soundtrack keeps
  /// playing.
  final VideoPlayerOptions? options;

  /// How long a video may take to load before it counts as failed, so a
  /// stalled network does not hold the story forever. `null` waits forever.
  final Duration? initializeTimeout;

  /// Creates the `video_player` controller, or `null` for the default.
  final VideoPlayerControllerFactory? factory;

  /// The controller [VideoPlayerWrappedAdapter] creates for [source] by
  /// default.
  static VideoPlayerController defaultFactory(
    WrappedVideoSource source,
    VideoPlayerOptions? options,
  ) {
    switch (source.type) {
      case WrappedMediaSourceType.network:
        return VideoPlayerController.networkUrl(
          Uri.parse(source.location),
          httpHeaders: source.headers,
          videoPlayerOptions: options,
        );
      case WrappedMediaSourceType.asset:
        return VideoPlayerController.asset(
          source.location,
          package: source.package,
          videoPlayerOptions: options,
        );
      case WrappedMediaSourceType.file:
        return fileController(source.location, options: options);
    }
  }

  @override
  WrappedVideoController create(WrappedVideoSource source) {
    try {
      final player = (factory ?? defaultFactory)(source, options);
      return VideoPlayerWrappedController(
        player,
        looping: source.looping,
        initializeTimeout: initializeTimeout,
      );
    } catch (error) {
      // Reported through initialize, so the story shows its error state.
      return VideoPlayerWrappedController.failed(error);
    }
  }
}

/// A [WrappedVideoController] backed by a `VideoPlayerController`.
///
/// Created by [VideoPlayerWrappedAdapter]; you rarely need it directly.
class VideoPlayerWrappedController implements WrappedVideoController {
  /// Wraps [player].
  VideoPlayerWrappedController(
    VideoPlayerController this.player, {
    this.looping = false,
    this.initializeTimeout,
  }) : _createError = null {
    player!.addListener(_onChange);
  }

  /// A controller that fails to initialize with [error], for sources that
  /// cannot be played here.
  VideoPlayerWrappedController.failed(Object error)
    : player = null,
      looping = false,
      initializeTimeout = null,
      _createError = error {
    _error.value = error;
  }

  /// The `video_player` controller, or `null` if it could not be created.
  final VideoPlayerController? player;

  /// Whether the video starts again when it ends.
  final bool looping;

  /// How long [initialize] may take, or `null` to wait forever.
  final Duration? initializeTimeout;

  final Object? _createError;
  final ValueNotifier<bool> _buffering = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _ready = ValueNotifier<bool>(false);
  final ValueNotifier<Object?> _error = ValueNotifier<Object?>(null);
  bool _disposed = false;

  void _onChange() {
    final p = player;
    if (p == null || _disposed) return;
    final v = p.value;
    _buffering.value = v.isBuffering;
    _ready.value = v.isInitialized;
    if (v.hasError && _error.value == null) {
      _error.value = v.errorDescription ?? 'The video could not be played.';
    }
  }

  @override
  Future<void> initialize() async {
    final p = player;
    if (p == null) throw _createError!;
    var future = p.initialize();
    final timeout = initializeTimeout;
    if (timeout != null) {
      future = future.timeout(
        timeout,
        onTimeout: () =>
            throw TimeoutException('The video did not load in time.', timeout),
      );
    }
    try {
      await future;
      if (_disposed) return;
      await p.setLooping(looping);
      _onChange();
    } catch (error) {
      if (!_disposed) _error.value = error;
      rethrow;
    }
  }

  bool get _usable =>
      !_disposed && player != null && player!.value.isInitialized;

  @override
  Future<void> play() async {
    if (_usable) await player!.play();
  }

  @override
  Future<void> pause() async {
    if (_usable) await player!.pause();
  }

  @override
  Future<void> seekTo(Duration position) async {
    if (_usable) await player!.seekTo(position);
  }

  @override
  Future<void> setVolume(double volume) async {
    if (_usable) await player!.setVolume(volume.clamp(0.0, 1.0));
  }

  @override
  ValueListenable<bool> get isBuffering => _buffering;

  @override
  ValueListenable<bool> get isReady => _ready;

  @override
  ValueListenable<Object?> get error => _error;

  @override
  Duration? get duration {
    final p = player;
    if (p == null || !p.value.isInitialized) return null;
    final d = p.value.duration;
    return d > Duration.zero ? d : null;
  }

  @override
  Duration get position => player?.value.position ?? Duration.zero;

  @override
  double? get aspectRatio {
    final p = player;
    if (p == null || !p.value.isInitialized) return null;
    final size = p.value.size;
    if (size.width <= 0 || size.height <= 0) return null;
    return size.width / size.height;
  }

  @override
  Widget buildView(BuildContext context) {
    final p = player;
    if (p == null) return const SizedBox.expand();
    return VideoPlayer(p);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final p = player;
    p?.removeListener(_onChange);
    _buffering.dispose();
    _ready.dispose();
    _error.dispose();
    await p?.dispose();
  }
}
