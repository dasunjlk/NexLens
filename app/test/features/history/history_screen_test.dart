import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/data/local/app_database.dart';
import 'package:nexlens/data/local/database_provider.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/history/data/history_repository.dart';
import 'package:nexlens/features/history/presentation/history_screen.dart';
import 'package:nexlens/features/result/presentation/result_screen.dart';

void main() {
  testWidgets('HistoryScreen shows empty state when no captures exist', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWith((ref) async => db)],
        child: const MaterialApp(home: HistoryScreen()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('No recognition history yet'), findsOneWidget);
    expect(find.text('Back to Camera'), findsOneWidget);
  });

  testWidgets(
    'HistoryScreen renders items, opens ResultScreen on tap, and deletes on confirm',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repository = HistoryRepository(database: db);

      await repository.saveRecognition(
        userId: 'local',
        imagePath: '',
        result: UnifiedResult(
          domain: RecognitionDomain.text,
          entity: 'Receipt',
          label: 'Grocery Receipt',
          payload: {'transcription': 'Milk \$3.50'},
          confidence: 0.91,
          dataSource: SourceAttribution(
            sourceName: 'ML Kit OCR',
            sourceType: 'on_device',
          ),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWith((ref) async => db)],
          child: const MaterialApp(home: HistoryScreen()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Grocery Receipt'), findsOneWidget);
      expect(find.text('Text'), findsOneWidget);
      expect(find.text('91%'), findsOneWidget);

      // Tap card -> opens ResultScreen
      await tester.tap(find.text('Grocery Receipt'));
      await tester.pumpAndSettle();

      expect(find.byType(ResultScreen), findsOneWidget);

      // Navigate back to HistoryScreen
      Navigator.of(tester.element(find.byType(ResultScreen))).pop();
      await tester.pumpAndSettle();

      // Delete item with confirmation dialog
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      expect(find.text('Delete from history?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Grocery Receipt'), findsNothing);
      expect(find.text('No recognition history yet'), findsOneWidget);
    },
  );
}
