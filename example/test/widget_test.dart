import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wrapped_story/wrapped_story.dart';
import 'package:wrapped_story_video_example/main.dart';

void main() {
  testWidgets('builds the story', (tester) async {
    await tester.pumpWidget(const VideoStoryApp());
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byType(WrappedStoryView), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
