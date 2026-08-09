import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile/providers/chat_gpt_provider.dart';
import 'package:mobile/providers/auth_provider.dart';
import 'package:mobile/providers/track_provider.dart';
import 'package:intl/intl.dart';

class ChatGPTCoachScreen extends StatefulWidget {
  const ChatGPTCoachScreen({super.key});

  @override
  State<ChatGPTCoachScreen> createState() => _ChatGPTCoachScreenState();
}

class _ChatGPTCoachScreenState extends State<ChatGPTCoachScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.user != null) {
        Provider.of<ChatGPTProvider>(context, listen: false).fetchHistory(auth.user!.id);
      }
    });
  }

  void _sendMessage() async {
    final aiProvider = Provider.of<ChatGPTProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final trackProvider = Provider.of<TrackProvider>(context, listen: false);
    
    if (auth.user == null) return;

    final text = _controller.text;
    _controller.clear();
    
    await aiProvider.sendMessage(
      auth.user!.id, 
      text, 
      nutritionContext: trackProvider.getDailyTotal(),
      userProfile: auth.user,
    );
    _scrollToBottom();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final aiProvider = Provider.of<ChatGPTProvider>(context);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Column(
        children: [
          Expanded(
            child: aiProvider.isLoading && aiProvider.messages.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    reverse: true,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: aiProvider.messages.length,
                    itemBuilder: (context, index) {
                      final chat = aiProvider.messages[index];
                      final DateTime date = DateTime.parse(chat['created_at']);
                      
                      bool showDateSeparator = false;
                      if (index == aiProvider.messages.length - 1) {
                        showDateSeparator = true;
                      } else {
                        final nextChat = aiProvider.messages[index + 1];
                        final nextDate = DateTime.parse(nextChat['created_at']);
                        if (date.day != nextDate.day || date.month != nextDate.month || date.year != nextDate.year) {
                          showDateSeparator = true;
                        }
                      }

                      return Column(
                        children: [
                          if (showDateSeparator) _buildDateSeparator(date),
                          _buildChatBubble(chat['question'] ?? '', true, date),
                          _buildChatBubble(chat['response'] ?? '', false, date),
                        ],
                      );
                    },
                  ),
          ),
          if (aiProvider.isSending && aiProvider.messages.isNotEmpty)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('ChatGPT is thinking...', style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey)),
            ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildDateSeparator(DateTime date) {
    String label;
    final now = DateTime.now();
    if (date.day == now.day && date.month == now.month && date.year == now.year) {
      label = "Today";
    } else if (date.day == now.day - 1 && date.month == now.month && date.year == now.year) {
      label = "Yesterday";
    } else {
      label = DateFormat('MMMM d, yyyy').format(date);
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 20),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12, color: Colors.blueGrey, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildChatBubble(String text, bool isUser, DateTime time) {
    if (text.isEmpty) return const SizedBox.shrink();
    
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isUser ? Colors.green[600] : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(15),
            topRight: const Radius.circular(15),
            bottomLeft: Radius.circular(isUser ? 15 : 0),
            bottomRight: Radius.circular(isUser ? 0 : 15),
          ),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: const Offset(0, 1)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              text,
              style: TextStyle(color: isUser ? Colors.white : Colors.black87, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('HH:mm').format(time),
              style: TextStyle(
                fontSize: 10,
                color: isUser ? Colors.white70 : Colors.black45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, -2)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Ask ChatGPT coach...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: Colors.blue[700],
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }
}
