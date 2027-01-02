// lib/screens/profile/assistant_chat_screen.dart
// Чат «Аля AI» (тонкий экран — логика в AssistantChatController, UI-слои).
import 'package:beauty_rosha/core/app_colors.dart';
import 'package:beauty_rosha/screens/profile/assistant_chat/assistant_chat_controller.dart';
import 'package:beauty_rosha/screens/profile/assistant_chat/chat_disclaimer.dart';
import 'package:beauty_rosha/screens/profile/assistant_chat/chat_input.dart';
import 'package:beauty_rosha/screens/profile/assistant_chat/message_bubble.dart';
import 'package:beauty_rosha/screens/profile/assistant_chat/thinking_indicator.dart';
import 'package:beauty_rosha/widgets/common/brand_app_bar.dart';
import 'package:material_ui/material_ui.dart';

/// Чат ассистента «Аля AI».
class AssistantChatScreen extends StatefulWidget {
  /// Создаёт экран.
  const AssistantChatScreen({super.key});

  @override
  State<AssistantChatScreen> createState() => _AssistantChatScreenState();
}

class _AssistantChatScreenState extends State<AssistantChatScreen> {
  final AssistantChatController _controller = AssistantChatController();
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
    _controller.init();
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _send() {
    final text = _input.text;
    _input.clear();
    _controller.send(text);
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      backgroundColor: context.colors.background,
      appBar: brandAppBar(
        context: context,
        title: const Text('Кошечка Аля AI'),
      ),
      body: Column(
        children: [
          Expanded(
            child: c.loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: c.messages.length + (c.sending ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == c.messages.length) {
                        return ThinkingIndicator(
                          thinking: c.thinking,
                          intervalMs: c.thinkingIntervalMs,
                        );
                      }
                      return MessageBubble(message: c.messages[i]);
                    },
                  ),
          ),
          ChatDisclaimer(text: c.disclaimer),
          ChatInput(
            controller: _input,
            focusNode: _focus,
            hint: c.hint,
            sending: c.sending,
            onSend: _send,
          ),
        ],
      ),
    );
  }
}
