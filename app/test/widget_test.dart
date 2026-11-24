// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/main.dart' as app;

void main() {
  testWidgets('main runs the NexLens app', (tester) async {
    app.main();

    await tester.pump();

    expect(find.text('NexLens'), findsOneWidget);
  });

  testWidgets('NexLens app shell renders', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: app.NexLensApp()));

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('NexLens'), findsOneWidget);
  });
}
