import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:mobile/data/models/models.dart';

class ChatGPTProvider with ChangeNotifier {
  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;
  bool _isSending = false;

  List<Map<String, dynamic>> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Dio _dio = Dio();

  // Your OpenAI Token
  final String _apiKey = "";

  Future<void> fetchHistory(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final snapshot = await _firestore.collection('chat_history')
          .where('user_id', isEqualTo: userId)
          .where('ai_provider', isEqualTo: 'gpt')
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
      debugPrint("Error fetching ChatGPT history: $e");
    }
  }

  Future<void> sendMessage(String userId, String text, {Map<String, dynamic>? nutritionContext, UserModel? userProfile}) async {
    final userMessage = {
      'user_id': userId,
      'question': text,
      'response': '...', 
      'created_at': DateTime.now().toIso8601String(),
    };

    _messages.insert(0, userMessage); // Insert at 0 because list is reversed
    _isSending = true;
    notifyListeners();

    try {
      // 1. Save user question to Firestore
      final docRef = await _firestore.collection('chat_history').add({
        'user_id': userId,
        'question': text,
        'response': '',
        'ai_provider': 'gpt',
        'created_at': DateTime.now().toIso8601String(),
      });

      // 2. Prepare the prompt with context if available
      String contextString = "";
      if (userProfile != null) {
        contextString += "User Profile: ${userProfile.gender}, ${userProfile.age} years old, ${userProfile.weight}kg, ${userProfile.height}cm, Activity: ${userProfile.activityLevel}.\n";
      }
      
      if (nutritionContext != null) {
        final consumed = nutritionContext['consumed'] ?? {};
        final target = nutritionContext['target'] ?? {};
        contextString += "Today's Intake: ${consumed['calories']?.toStringAsFixed(0)}/${target['calories']?.toStringAsFixed(0)} kcal "
                        "(${consumed['protein']?.toStringAsFixed(1)}g P, ${consumed['carbs']?.toStringAsFixed(1)}g C, ${consumed['fat']?.toStringAsFixed(1)}g F).\n";
      }

      String fullPrompt = contextString.isNotEmpty ? "Context:\n$contextString\nUser Question: $text" : text;

      // 3. Call OpenAI API
      final aiResponse = await _getChatGPTResponse(fullPrompt);

      // 4. Update Firestore with AI response
      await docRef.update({'response': aiResponse});

      // 5. Update local state
      _messages.first['response'] = aiResponse;
      _isSending = false;
      notifyListeners();
    } catch (e) {
      _messages.first['response'] = "Error: ${e.toString()}";
      _isSending = false;
      notifyListeners();
    }
  }

  Future<String> _getChatGPTResponse(String prompt) async {
    try {
      final response = await _dio.post(
        'https://api.openai.com/v1/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer $_apiKey',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': 'gpt-3.5-turbo',
          'messages': [
            {
              'role': 'system', 
              'content': 'You are a Nutrition and Daily Food Recommendation Coach. '
                         'Your goal is to help users manage their diet based on their profile and daily intake. '
                         'You MUST answer questions about: food, nutrition, recipes, daily calorie targets, '
                         'remaining calories, and what the user should eat next based on their data. '
                         'If a user asks about unrelated topics (politics, sports, etc.), politely steer them back to nutrition.'
            },
            {'role': 'user', 'content': prompt}
          ],
          'temperature': 0.7,
        },
      );

      return response.data['choices'][0]['message']['content'].trim();
    } catch (e) {
      debugPrint("OpenAI API Error: $e");
      return "I'm sorry, I couldn't reach the ChatGPT server. Please check your token or internet connection.";
    }
  }
}
