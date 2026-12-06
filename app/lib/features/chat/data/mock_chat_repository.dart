import '../domain/chat_message.dart';

class MockChatRepository {
  const MockChatRepository();

  List<ChatMessage> getInitialMessages() {
    final now = DateTime.now();
    return [
      ChatMessage(
        id: '1',
        text: 'Is it vegan?',
        isUser: true,
        timestamp: now.subtract(const Duration(minutes: 2)),
      ),
      ChatMessage(
        id: '2',
        text: 'Ingredients list no animal products.',
        isUser: false,
        timestamp: now.subtract(const Duration(minutes: 2)),
        sourceAttribution: 'Source: Open Food Facts',
      ),
      ChatMessage(
        id: '3',
        text: 'Is it fresh?',
        isUser: true,
        timestamp: now.subtract(const Duration(minutes: 1)),
      ),
      ChatMessage(
        id: '4',
        text: "I can't tell this from the image or data.",
        isUser: false,
        timestamp: now.subtract(const Duration(minutes: 1)),
      ),
    ];
  }

  Future<ChatMessage> getResponse(String userQuery) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final lower = userQuery.toLowerCase().trim();

    String replyText;
    String? source;

    if (lower.contains('allergen')) {
      replyText = 'Contains Wheat, Oats, and Tree Nuts (Almonds).';
      source = 'Source: Open Food Facts';
    } else if (lower.contains('compare')) {
      replyText = '20% lower in sugar than average biscuit brands.';
      source = 'Source: Open Food Facts';
    } else if (lower.contains('vegan')) {
      replyText = 'Ingredients list no animal products.';
      source = 'Source: Open Food Facts';
    } else {
      replyText = 'Based on the scanned item data: $userQuery is supported.';
      source = 'Source: NexLens AI Assistant';
    }

    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: replyText,
      isUser: false,
      timestamp: DateTime.now(),
      sourceAttribution: source,
    );
  }
}
