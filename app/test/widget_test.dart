import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/main.dart';

void main() {
  testWidgets('NexLensApp renders NexLens text', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: NexLensApp()));
    expect(find.text('NexLens'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();
  });
}
