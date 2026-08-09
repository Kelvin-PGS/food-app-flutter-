import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile/providers/auth_provider.dart';
import 'package:mobile/providers/ai_provider.dart';
import 'package:mobile/providers/track_provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class CoachScreen extends StatefulWidget {
  const CoachScreen({super.key});

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = Provider.of<AuthProvider>(context, listen: false).user?.id;
      if (userId != null) {
        Provider.of<AIProvider>(context, listen: false).fetchHistory(userId);
      }
    });
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.minScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final aiProvider = Provider.of<AIProvider>(context);

    if (kIsWeb) {
      return _buildWebNotSupportedUI();
    }

    if (!aiProvider.isModelLoaded && !aiProvider.isDownloading) {
      return _buildInitializationUI(aiProvider);
    }

    if (aiProvider.isDownloading) {
      return _buildDownloadingUI(aiProvider);
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF4CAF50), // Green Appbar from chat.jpg
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Nutrition Coach AI',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: aiProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    reverse: true,
                    padding: const EdgeInsets.all(15),
                    itemCount: aiProvider.messages.length,
                    itemBuilder: (context, index) {
                      final message = aiProvider.messages[index];
                      return _buildChatBubble(message);
                    },
                  ),
          ),
          if (aiProvider.isSending)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('Coach is thinking...',
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
            ),
          _buildInputArea(aiProvider),
        ],
      ),
    );
  }

  Widget _buildInputArea(AIProvider aiProvider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: const InputDecoration(
                hintText: 'Tanya menu sehat...',
                border: InputBorder.none,
              ),
              onSubmitted: (_) => _sendMessage(aiProvider),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send_rounded, color: Color(0xFF4CAF50)),
            onPressed: () => _sendMessage(aiProvider),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(Map<String, dynamic> message) {
    // Strictly identify sender
    final bool isMe = message['role'] == 'user' || (message['question'] != null && message['role'] == null);
    
    // Safely extract content from any possible field name (backward compatibility)
    final String content = (message['content']?.toString() ?? 
                           message['question']?.toString() ?? 
                           message['response']?.toString() ?? 
                           '').trim();

    // Don't render empty bubbles
    if (content.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            decoration: BoxDecoration(
              color: isMe ? const Color(0xFF4CAF50) : Colors.grey.shade100,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(15),
                topRight: const Radius.circular(15),
                bottomLeft: Radius.circular(isMe ? 15 : 0),
                bottomRight: Radius.circular(isMe ? 0 : 15),
              ),
            ),
            child: Text(
              content,
              style: TextStyle(
                fontSize: 16,
                color: isMe ? Colors.white : Colors.black87,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat('HH:mm').format(_parseDate(message['created_at'])),
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  DateTime _parseDate(dynamic date) {
    if (date == null) return DateTime.now();
    if (date is DateTime) return date;
    if (date is Timestamp) return date.toDate();
    if (date is String) return DateTime.tryParse(date) ?? DateTime.now();
    return DateTime.now();
  }

  void _showToast(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(isError ? Icons.error_outline : Icons.check_circle_outline,
                color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
                child: Text(message,
                    style: const TextStyle(fontWeight: FontWeight.bold))),
          ],
        ),
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF4CAF50),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _sendMessage(AIProvider aiProvider) async {
    if (_messageController.text.trim().isEmpty) return;

    final userId = Provider.of<AuthProvider>(context, listen: false).user?.id;
    if (userId == null) return;

    final text = _messageController.text;
    _messageController.clear();

    // Get nutrition context
    final trackProvider = Provider.of<TrackProvider>(context, listen: false);
    final nutritionContext = trackProvider.getDailyTotal();

    await aiProvider.sendMessage(userId, text,
        nutritionContext: nutritionContext);
    _scrollToBottom();
  }

  Widget _buildInitializationUI(AIProvider aiProvider) {
    return FutureBuilder<bool>(
      future:
          Provider.of<AIProvider>(context, listen: false).checkModelExists(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final exists = snapshot.data ?? false;
        if (!exists) {
          return _buildDownloadRequiredUI(aiProvider);
        }

        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(40.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.bolt_rounded,
                      size: 100, color: Color(0xFF4CAF50)),
                  const SizedBox(height: 30),
                  const Text(
                    'AI Coach Ready',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 15),
                  Icon(
                    exists
                        ? Icons.check_circle_outline_rounded
                        : Icons.info_outline_rounded,
                    size: 80,
                    color: exists ? const Color(0xFF4CAF50) : Colors.orange,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    exists ? 'Model Ready' : 'AI Model Required',
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    exists
                        ? 'The model is downloaded. Press the button below to start the AI engine and begin coaching.'
                        : 'To use the AI Health Coach, you need to download a 1.1 GB local AI model (Qwen 1.5B).',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 40),
                  if (!exists)
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: () => aiProvider.downloadModel(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4CAF50),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30)),
                        ),
                        child: const Text('Download Model',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                      ),
                    )
                  else if (aiProvider.isLoading)
                    const Column(
                      children: [
                        CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF4CAF50))),
                        SizedBox(height: 20),
                        Text('Starting Engine...',
                            style: TextStyle(color: Colors.grey)),
                      ],
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: () async {
                          try {
                            await aiProvider.initModel();
                            if (aiProvider.isModelLoaded) {
                              _showToast('AI Engine started successfully!');
                            } else {
                              _showToast(
                                  'Failed to start AI Engine. Check logs.',
                                  isError: true);
                            }
                          } catch (e) {
                            _showToast('Error: $e', isError: true);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4CAF50),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30)),
                        ),
                        child: const Text('Start AI Engine',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                  const SizedBox(height: 20),
                  TextButton.icon(
                    onPressed: () => setState(() {}),
                    icon: const Icon(Icons.refresh_rounded, color: Colors.grey),
                    label: const Text('Check Again',
                        style: TextStyle(color: Colors.grey)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDownloadRequiredUI(AIProvider aiProvider) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_download_outlined,
                  size: 100, color: Color(0xFF4CAF50)),
              const SizedBox(height: 30),
              const Text(
                'AI Model Required',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              const Text(
                'To use the local AI Coach, you need to download the 1.1 GB Qwen model file once.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: () => aiProvider.downloadModel(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text('Download Model (1.1 GB)',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
              TextButton.icon(
                onPressed: () => setState(() {}),
                icon: const Icon(Icons.refresh_rounded, color: Colors.grey),
                label: const Text('Check Again',
                    style: TextStyle(color: Colors.grey)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDownloadingUI(AIProvider aiProvider) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50))),
              const SizedBox(height: 30),
              Text(
                'Downloading Model... ${(aiProvider.downloadProgress * 100).toStringAsFixed(1)}%',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              LinearProgressIndicator(
                value: aiProvider.downloadProgress,
                backgroundColor: Colors.grey.shade200,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
              ),
              const SizedBox(height: 20),
              const Text(
                'Don\'t close this app until download success',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.orange,
                    fontWeight: FontWeight.bold,
                    fontSize: 13),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => aiProvider.cancelDownload(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.redAccent),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text('Cancel Download',
                      style: TextStyle(color: Colors.redAccent)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWebNotSupportedUI() {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.phonelink_erase_rounded,
                  size: 100, color: Colors.orange),
              SizedBox(height: 20),
              Text(
                'Mobile Required',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 10),
              Text(
                'The Qwen Local AI Coach requires high-performance native libraries that are only available on Android and iOS devices. \n\nPlease run this app on an Emulator or a Physical Phone to use the AI features.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
