import 'package:flutter/widgets.dart';
import 'package:wrapped_story/wrapped_story.dart';
import 'package:wrapped_story_video/wrapped_story_video.dart';

const _butterfly = WrappedVideoSource.network(
  'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4',
);
const _bee = WrappedVideoSource.network(
  'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
  looping: true,
);

void main() => runApp(const VideoStoryApp());

/// A story with video slides, built on the widgets layer only.
class VideoStoryApp extends StatelessWidget {
  /// Creates the app.
  const VideoStoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: const Color(0xFF150E0D),
      debugShowCheckedModeBanner: false,
      builder: (context, _) => WrappedStoryView(
        videoAdapter: const VideoPlayerWrappedAdapter(),
        slides: [
          // As long as the video, with a caption over it.
          WrappedSlide.video(
            id: 'butterfly',
            title: 'Your best moment',
            video: _butterfly,
            builder: (context, slide) => RevealWordByWord(
              'The day it | all clicked',
              style: WrappedTheme.of(context).headingStyle(40),
            ),
          ),
          // Glow background with a looping video sticker.
          WrappedSlide(
            id: 'sticker',
            title: 'Badge unlocked',
            cues: const [WrappedCue.cannons(Duration(milliseconds: 900))],
            builder: (context, slide) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const RevealPop(
                  child: ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(20)),
                    child: SizedBox(
                      width: 200,
                      height: 260,
                      child: WrappedVideo(source: _bee, holdsProgress: false),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                RevealWordByWord(
                  'Busy as a bee',
                  style: WrappedTheme.of(context).headingStyle(40),
                  delay: const Duration(milliseconds: 400),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
