import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/responsive_layout.dart';
import '../providers/chat_provider.dart';
import 'widgets/chat_bubble.dart';
import 'widgets/chat_input_bar.dart';
import 'widgets/chat_top_bar.dart';
import 'widgets/result_context_header.dart';
import 'widgets/suggested_question_pills.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleSend([String? query]) {
    final text = query ?? _inputController.text;
    if (text.trim().isEmpty) return;

    ref.read(chatProvider.notifier).sendMessage(text);
    _inputController.clear();

    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F8),
      appBar: const ChatTopBar(),
      body: Column(
        children: [
          // Top Grounded Context Card
          const ResultContextHeader(),

          // Message History List
          Expanded(
            child: ResponsiveLayout(
              mobile: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                itemCount:
                    chatState.messages.length + (chatState.isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == chatState.messages.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }
                  return ChatBubble(message: chatState.messages[index]);
                },
              ),
              maxTabletWidth: 700,
            ),
          ),

          // Suggested Follow-up Pills
          SuggestedQuestionPills(
            questions: chatState.suggestedQuestions,
            onSelectQuestion: (q) => _handleSend(q),
          ),

          // Bottom Chat Input Bar
          ChatInputBar(controller: _inputController, onSend: _handleSend),
        ],
      ),
    );
  }
}
