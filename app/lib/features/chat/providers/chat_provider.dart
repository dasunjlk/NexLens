import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_chat_repository.dart';
import '../domain/chat_message.dart';

class ChatState {
  final List<ChatMessage> messages;
  final bool isLoading;
  final List<String> suggestedQuestions;

  const ChatState({
    required this.messages,
    required this.isLoading,
    required this.suggestedQuestions,
  });

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isLoading,
    List<String>? suggestedQuestions,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      suggestedQuestions: suggestedQuestions ?? this.suggestedQuestions,
    );
  }
}

final mockChatRepositoryProvider = Provider<MockChatRepository>(
  (ref) => const MockChatRepository(),
);

class ChatNotifier extends Notifier<ChatState> {
  int _nextId = 100;

  @override
  ChatState build() {
    final repo = ref.read(mockChatRepositoryProvider);
    return ChatState(
      messages: repo.getInitialMessages(),
      isLoading: false,
      suggestedQuestions: const ['Allergens?', 'Compare'],
    );
  }

  Future<void> sendMessage(String text) async {
    final query = text.trim();
    if (query.isEmpty || state.isLoading) return;

    final userMsg = ChatMessage(
      id: 'user_${_nextId++}',
      text: query,
      isUser: true,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isLoading: true,
    );

    final repo = ref.read(mockChatRepositoryProvider);
    final botMsg = await repo.getResponse(query);
    if (!ref.mounted) return;

    state = state.copyWith(
      messages: [...state.messages, botMsg],
      isLoading: false,
    );
  }
}

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(
  ChatNotifier.new,
);
