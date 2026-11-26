import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/main.dart';

void main() {
  testWidgets('NexLensApp renders NexLens text', (WidgetTester tester) async {
    await tester.pumpWidget(const NexLensApp());
    expect(find.text('NexLens'), findsOneWidget);
  });
}
