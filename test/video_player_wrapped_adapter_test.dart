import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:wrapped_story/wrapped_story.dart';
import 'package:wrapped_story_video/wrapped_story_video.dart';

/// A video platform that answers like a real one, without playing anything.
class FakeVideoPlatform extends VideoPlayerPlatform {
  final List<String> calls = [];
  final Map<int, StreamController<VideoEvent>> events = {};
  bool autoInitialize = true;
  int _next = 0;

  @override
  Future<void> init() async {}

  @override
  // The default createWithOptions calls this on every interface version.
  // ignore: deprecated_member_use
  Future<int?> create(DataSource dataSource) async {
    final id = _next++;
    final c = events[id] = StreamController<VideoEvent>();
    calls.add('create ${dataSource.sourceType.name}');
    if (autoInitialize) {
      c.add(
        VideoEvent(
          eventType: VideoEventType.initialized,
          duration: const Duration(seconds: 3),
          size: const Size(1920, 1080),
        ),
      );
    }
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => events[playerId]!.stream;

  @override
  Future<void> dispose(int playerId) async {
    calls.add('dispose');
    await events.remove(playerId)?.close();
  }

  @override
  Future<void> setLooping(int playerId, bool looping) async =>
      calls.add('looping $looping');

  @override
  Future<void> play(int playerId) async => calls.add('play');

  @override
  Future<void> pause(int playerId) async => calls.add('pause');

  @override
  Future<void> setVolume(int playerId, double volume) async =>
      calls.add('volume $volume');

  @override
  Future<void> seekTo(int playerId, Duration position) async =>
      calls.add('seek ${position.inMilliseconds}');

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;

  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async =>
      calls.add('mix $mixWithOthers');

  @override
  // ignore: deprecated_member_use
  Widget buildView(int playerId) => const ColoredBox(color: Color(0xFF000000));

  void buffering(int id, bool start) => events[id]!.add(
    VideoEvent(
      eventType: start
          ? VideoEventType.bufferingStart
          : VideoEventType.bufferingEnd,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeVideoPlatform platform;

  setUp(() {
    platform = FakeVideoPlatform();
    VideoPlayerPlatform.instance = platform;
  });

  const network = WrappedVideoSource.network('https://example.com/a.mp4');

  test('initializes and reports length, ratio and readiness', () async {
    final video = const VideoPlayerWrappedAdapter().create(network);
    expect(video.isReady.value, isFalse);
    expect(video.duration, isNull);
    await video.initialize();
    expect(video.isReady.value, isTrue);
    expect(video.duration, const Duration(seconds: 3));
    expect(video.aspectRatio, closeTo(16 / 9, 1e-9));
    expect(platform.calls.first, 'create network');
    expect(platform.calls.last, 'looping false');
    await video.dispose();
    expect(platform.calls.last, 'dispose');
  });

  test('play, pause, volume and seek reach the platform', () async {
    final video = const VideoPlayerWrappedAdapter().create(network);
    // Calls before initialize are ignored, not errors.
    await video.play();
    await video.initialize();
    await video.play();
    await video.setVolume(0);
    await video.seekTo(const Duration(milliseconds: 500));
    await video.pause();
    expect(
      platform.calls,
      containsAllInOrder(['play', 'volume 0.0', 'seek 500', 'pause']),
    );
    expect(platform.calls.where((c) => c == 'play'), hasLength(1));
    await video.dispose();
  });

  test('looping sources loop', () async {
    final video = const VideoPlayerWrappedAdapter().create(
      const WrappedVideoSource.asset('a.mp4', looping: true),
    );
    await video.initialize();
    expect(platform.calls.first, 'create asset');
    expect(platform.calls.last, 'looping true');
    await video.dispose();
  });

  test('buffering events are forwarded', () async {
    final video = const VideoPlayerWrappedAdapter().create(network);
    await video.initialize();
    platform.buffering(0, true);
    await pumpEventQueue();
    expect(video.isBuffering.value, isTrue);
    platform.buffering(0, false);
    await pumpEventQueue();
    expect(video.isBuffering.value, isFalse);
    await video.dispose();
  });

  test('file sources work where dart:io exists', () async {
    final video = const VideoPlayerWrappedAdapter().create(
      const WrappedVideoSource.file('/tmp/a.mp4'),
    );
    await video.initialize();
    expect(platform.calls.first, 'create file');
    await video.dispose();
  });

  test('options are passed to video_player', () async {
    final video = VideoPlayerWrappedAdapter(
      options: VideoPlayerOptions(mixWithOthers: true),
    ).create(network);
    await video.initialize();
    expect(platform.calls, contains('mix true'));
    await video.dispose();
  });

  test('a source that cannot be created fails on initialize', () async {
    final video = VideoPlayerWrappedAdapter(
      factory: (source, options) => throw UnsupportedError('nope'),
    ).create(network);
    expect(video.error.value, isA<UnsupportedError>());
    await expectLater(video.initialize(), throwsUnsupportedError);
    await video.dispose();
  });

  test('a video that never loads times out', () async {
    platform.autoInitialize = false;
    final video = const VideoPlayerWrappedAdapter(
      initializeTimeout: Duration(milliseconds: 50),
    ).create(network);
    await expectLater(video.initialize(), throwsA(isA<TimeoutException>()));
    expect(video.error.value, isA<TimeoutException>());
    await video.dispose();
  });

  testWidgets('a video slide lasts as long as its video', (tester) async {
    tester.view
      ..physicalSize = const Size(405, 720)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = WrappedController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(405, 720)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: WrappedStoryView(
            controller: controller,
            videoAdapter: const VideoPlayerWrappedAdapter(),
            slides: [
              WrappedSlide.video(id: 'clip', video: network),
              const WrappedSlide(id: 'after'),
            ],
          ),
        ),
      ),
    );
    // Let the fake platform's initialized event arrive.
    await tester.runAsync(pumpEventQueue);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(platform.calls, contains('play'));

    // About 2.4 s in: still on the 3 s video.
    for (var i = 0; i < 140; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(controller.index, 0);
    expect(controller.progress.value, inExclusiveRange(0.6, 0.95));
    // Past 3 s: on to the next slide.
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(controller.index, 1);

    // The player is released once the slide has left.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.runAsync(pumpEventQueue);
    expect(platform.calls, contains('dispose'));
    await tester.pumpWidget(const SizedBox());
  });
}
