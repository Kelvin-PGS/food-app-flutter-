import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile/core/llama/llama_loader.dart';
import 'package:mobile/core/services/local_model_service.dart';
import 'package:mobile/data/models/models.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class AIProvider with ChangeNotifier {
  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;
  bool _isSending = false;
  bool _isModelLoaded = false;
  double _downloadProgress = 0.0;
  bool _isDownloading = false;

  LlamaWrapper? _llama;
  final LocalModelService _modelService = LocalModelService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  bool get isModelLoaded => _isModelLoaded;
  double get downloadProgress => _downloadProgress;
  bool get isDownloading => _isDownloading;
  
  Future<bool> checkModelExists() async {
    return await _modelService.isModelDownloaded();
  }

  Future<void> initModel() async {
    if (_isModelLoaded) return;
    
    debugPrint("AI: Starting model initialization...");
    _isLoading = true;
    notifyListeners();

    try {
      final isDownloaded = await _modelService.isModelDownloaded();
      if (!isDownloaded) {
        debugPrint("AI: Initialization aborted - model not found on disk.");
        _isLoading = false;
        notifyListeners();
        return;
      }

      final directory = await getApplicationDocumentsDirectory();
      final modelPath = '${directory.path}/${LocalModelService.modelFileName}';
      debugPrint("AI: Loading model from $modelPath");
      
      // The heavy synchronous call
      _llama = LlamaWrapper(modelPath);
      
      if (_llama != null) {
        debugPrint("AI: Model loaded successfully!");
        _isModelLoaded = true;
      } else {
        debugPrint("AI: LlamaWrapper returned null.");
      }
    } catch (e) {
      debugPrint("AI: ERROR during initialization: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> downloadModel() async {
    _isDownloading = true;
    _downloadProgress = 0.0;
    notifyListeners();

    await _modelService.downloadModel(
      onProgress: (progress) {
        _downloadProgress = progress;
        notifyListeners();
      },
      onComplete: () async {
        _isDownloading = false;
        notifyListeners();
        await initModel();
      },
      onError: (error) {
        _isDownloading = false;
        debugPrint("Download error: $error");
        notifyListeners();
      },
    );
  }

  void cancelDownload() {
    _modelService.cancelDownload();
    _isDownloading = false;
    _downloadProgress = 0.0;
    notifyListeners();
  }

  Future<void> clearModel() async {
    await _modelService.deleteModel();
    _llama?.dispose();
    _llama = null;
    _isModelLoaded = false;
    notifyListeners();
  }

  Future<void> fetchHistory(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final snapshot = await _firestore.collection('chat_history')
          .where('user_id', isEqualTo: userId)
          .where('ai_provider', isEqualTo: 'qwen')
          .orderBy('created_at', descending: true)
          .get();

      _messages = snapshot.docs.map((doc) => {
        'id': doc.id,
        ...doc.data(),
      }).toList();
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint("Error fetching chat history: $e");
    }
  }

  Future<void> sendMessage(String userId, String text, {Map<String, dynamic>? nutritionContext}) async {
    if (!_isModelLoaded) {
      await initModel();
      if (!_isModelLoaded) return;
    }

    final userMessage = {
      'user_id': userId,
      'role': 'user',
      'content': text,
      'created_at': DateTime.now(),
    };

    _messages.insert(0, userMessage);
    _isSending = true;
    notifyListeners();

    try {
      // 1. Save user question to Firestore
      await _firestore.collection('chat_history').add({
        'user_id': userId,
        'question': text,
        'ai_provider': 'qwen',
        'created_at': FieldValue.serverTimestamp(),
      });

      // 2. Generate Local Response
      // Format nutrition data for the prompt
      String nutritionData = "No data yet for today.";
      if (nutritionContext != null) {
        nutritionData = "Today's Totals: ${nutritionContext['calories']?.toStringAsFixed(0)} kcal, "
                        "P: ${nutritionContext['protein']?.toStringAsFixed(1)}g, "
                        "C: ${nutritionContext['carbs']?.toStringAsFixed(1)}g, "
                        "F: ${nutritionContext['fat']?.toStringAsFixed(1)}g.";
      }

      // Enhanced ChatML prompt with nutrition context
      String prompt = "<|im_start|>system\nYou are a helpful Nutrition Coach. "
                      "Use this data to advise the user: $nutritionData. "
                      "Answer food questions only. NEVER talk for the user. "
                      "STOP immediately after your answer.<|im_end|>\n"
                      "<|im_start|>user\n$text<|im_end|>\n"
                      "<|im_start|>assistant\n";
      
      String aiResponse = "";
      
      // Add a placeholder for AI response
      final aiMessage = {
        'user_id': userId,
        'role': 'assistant',
        'content': '...',
        'created_at': DateTime.now(),
      };
      _messages.insert(0, aiMessage);
      notifyListeners();
      
      // Starting generation
      _llama!.generate(prompt);
      
      // Listen to the stream for tokens
      await for (final token in _llama!.stream) {
        if (token == "[DONE]") break;
        if (token.startsWith("Error:")) {
          aiResponse = token;
          break;
        }
        
        // Stop filter: prevents the AI from halluncinating the user's next turn
        if (aiResponse.contains("User:") || aiResponse.contains("<|im_start|>")) {
           aiResponse = aiResponse.split("User:")[0].split("<|im_start|>")[0].trim();
           break;
        }

        aiResponse += token;
        _messages.first['content'] = aiResponse;
        notifyListeners();
      }

      // 3. Update Firestore (or save new doc for assistant response)
      await _firestore.collection('chat_history').add({
        'user_id': userId,
        'role': 'assistant',
        'content': aiResponse,
        'ai_provider': 'qwen',
        'created_at': FieldValue.serverTimestamp(),
      });

      _isSending = false;
      notifyListeners();
    } catch (e) {
      _messages.first['content'] = "Error: Local AI engine failed.";
      _isSending = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _llama?.dispose();
    super.dispose();
  }
}