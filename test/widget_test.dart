
import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_lab/main.dart';

void main() {
  testWidgets('NewsApp smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(NewsApp());

    // Verify the app bar title is present.
    expect(find.text('Top Headlines'), findsOneWidget);
  });
}