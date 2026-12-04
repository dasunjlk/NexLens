import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/features/chat/data/mock_chat_repository.dart';
import 'package:nexlens/features/chat/providers/chat_provider.dart';

void main() {
  group('MockChatRepository', () {
    const repository = MockChatRepository();

    test('returns initial grounded conversation messages', () {
      final messages = repository.getInitialMessages();

      expect(messages.length, 4);
      expect(messages.first.isUser, isTrue);
      expect(messages.last.isUser, isFalse);
      expect(messages.last.text, "I can't tell this from the image or data.");
    });

    test(
      'returns expected responses for allergens, compare, vegan, and fallback',
      () async {
        final allergenReply = await repository.getResponse('Any allergens?');
        expect(allergenReply.isUser, isFalse);
        expect(
          allergenReply.text,
          'Contains Wheat, Oats, and Tree Nuts (Almonds).',
        );
        expect(allergenReply.sourceAttribution, 'Source: Open Food Facts');

        final compareReply = await repository.getResponse('Compare');
        expect(
          compareReply.text,
          '20% lower in sugar than average biscuit brands.',
        );

        final veganReply = await repository.getResponse('VEGAN?');
        expect(veganReply.text, 'Ingredients list no animal products.');

        final fallbackReply = await repository.getResponse('Calories per bar?');
        expect(
          fallbackReply.text,
          'Based on the scanned item data: Calories per bar? is supported.',
        );
        expect(fallbackReply.sourceAttribution, 'Source: NexLens AI Assistant');
      },
    );
  });

  group('ChatNotifier', () {
    test(
      'loads initial state and appends trimmed user and bot messages',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final initialState = container.read(chatProvider);
        expect(initialState.messages.length, 4);
        expect(initialState.isLoading, isFalse);
        expect(initialState.suggestedQuestions, ['Allergens?', 'Compare']);

        final notifier = container.read(chatProvider.notifier);
        final future = notifier.sendMessage('  Compare  ');

        expect(container.read(chatProvider).isLoading, isTrue);
        expect(container.read(chatProvider).messages.length, 5);
        expect(container.read(chatProvider).messages.last.text, 'Compare');

        await future;

        final afterState = container.read(chatProvider);
        expect(afterState.isLoading, isFalse);
        expect(afterState.messages.length, 6);
        expect(
          afterState.messages.last.text,
          '20% lower in sugar than average biscuit brands.',
        );
      },
    );

    test(
      'ignores empty messages and prevents concurrent sends while loading',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final notifier = container.read(chatProvider.notifier);
        await notifier.sendMessage('   ');
        expect(container.read(chatProvider).messages.length, 4);

        final firstSend = notifier.sendMessage('Allergens?');
        final secondSend = notifier.sendMessage('Compare');
        await Future.wait([firstSend, secondSend]);

        final finalState = container.read(chatProvider);
        expect(finalState.messages.length, 6);
        expect(finalState.isLoading, isFalse);
      },
    );
  });
}
