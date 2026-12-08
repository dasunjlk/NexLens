import 'package:material_ui/material_ui.dart';

import '../../../result/presentation/widgets/bottom_chat_bar.dart';

class ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final bool enabled;

  const ChatInputBar({
    super.key,
    required this.controller,
    required this.onSend,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return BottomChatBar(
      controller: controller,
      onSend: onSend,
      enabled: enabled,
    );
  }
}
