import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/duck_cli_service.dart';
import '../models/connection_status.dart';

class Message {
  final String content;
  final bool isUser;
  final DateTime timestamp;
  final bool isLoading;

  Message({
    required this.content,
    required this.isUser,
    required this.timestamp,
    this.isLoading = false,
  });
}

class QuickCommand {
  final String command;
  final String label;
  QuickCommand(this.command, this.label);
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<Message> _messages = [];
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;

  static final List<QuickCommand> _quickCommands = [
    QuickCommand('help', 'Help'),
    QuickCommand('status', 'Status'),
    QuickCommand('tools', 'List Tools'),
    QuickCommand('android_screenshot', 'Screenshot'),
  ];

  @override
  void initState() {
    super.initState();
    _messages.add(Message(
      content: '👋 Hello! I\'m DuckBot.\n\nSend me a command or use quick actions below.',
      isUser: false,
      timestamp: DateTime.now(),
    ));
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _isSending) return;

    final messageText = text.trim();
    _messageController.clear();

    setState(() {
      _messages.add(Message(
        content: messageText,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _messages.add(Message(
        content: '',
        isUser: false,
        timestamp: DateTime.now(),
        isLoading: true,
      ));
    });

    _scrollToBottom();

    final service = context.read<DuckCLIService>();

    try {
      String response;

      if (service.state == DuckCLIConnectionState.connected) {
        final result = await service.sendCommand(messageText);
        response = result ?? 'Command executed (no output)';
      } else {
        response = '⚠️ Not connected to duck-cli.\n\nGo to Connect tab to establish a connection first.';
      }

      setState(() {
        _messages.removeLast(); // Remove loading message
        _messages.add(Message(
          content: response,
          isUser: false,
          timestamp: DateTime.now(),
        ));
      });
    } catch (e) {
      setState(() {
        _messages.removeLast();
        _messages.add(Message(
          content: '❌ Error: $e',
          isUser: false,
          timestamp: DateTime.now(),
        ));
      });
    }

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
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
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF16213E),
        title: const Row(
          children: [
            Text('🦆', style: TextStyle(fontSize: 20)),
            SizedBox(width: 8),
            Text('Chat', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              setState(() {
                _messages.clear();
                _messages.add(Message(
                  content: 'Chat cleared. How can I help?',
                  isUser: false,
                  timestamp: DateTime.now(),
                ));
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Connection Warning
          _buildConnectionWarning(),

          // Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return _buildMessage(_messages[index]);
              },
            ),
          ),

          // Quick Commands
          _buildQuickCommands(),

          // Input
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildConnectionWarning() {
    final service = context.watch<DuckCLIService>();
    final isConnected = service.state == DuckCLIConnectionState.connected;

    if (isConnected) return const SizedBox();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.amber.withAlpha(30),
      child: Row(
        children: [
          const Icon(Icons.warning_amber, color: Colors.amber, size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Not connected - commands will be local only',
              style: TextStyle(color: Colors.amber, fontSize: 12),
            ),
          ),
          TextButton(
            onPressed: () {
              DefaultTabController.of(context).animateTo(3); // Connect tab
            },
            child: const Text('Connect', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage(Message message) {
    if (message.isLoading) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF16213E),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFFB36B00),
                ),
              ),
              SizedBox(width: 12),
              Text(
                'Thinking...',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: message.isUser
              ? Colors.orange.withAlpha(30)
              : const Color(0xFF16213E),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(message.isUser ? 16 : 4),
            bottomRight: Radius.circular(message.isUser ? 4 : 16),
          ),
          border: Border.all(
            color: message.isUser
                ? Colors.orange.withAlpha(50)
                : Colors.grey.withAlpha(20),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              message.content,
              style: TextStyle(
                color: message.isUser ? Colors.orange : Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatTime(message.timestamp),
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey.withAlpha(150),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickCommands() {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: _quickCommands.length,
        itemBuilder: (context, index) {
          final cmd = _quickCommands[index];
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              avatar: const Icon(Icons.bolt, size: 14),
              label: Text(cmd.label),
              backgroundColor: Colors.white.withAlpha(10),
              side: BorderSide(color: Colors.grey.withAlpha(50)),
              labelStyle: const TextStyle(fontSize: 12),
              onPressed: () => _sendMessage(cmd.command),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF16213E),
        border: Border(
          top: BorderSide(color: Colors.grey.withAlpha(20)),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Type a command...',
                  hintStyle: const TextStyle(color: Colors.grey),
                  filled: true,
                  fillColor: Colors.white.withAlpha(10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
                onSubmitted: _sendMessage,
                textInputAction: TextInputAction.send,
              ),
            ),
            const SizedBox(width: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.orange,
                borderRadius: BorderRadius.circular(24),
              ),
              child: IconButton(
                icon: _isSending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send),
                color: Colors.white,
                onPressed: _isSending
                    ? null
                    : () => _sendMessage(_messageController.text),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
