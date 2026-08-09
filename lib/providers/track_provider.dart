import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile/core/services/local_storage_service.dart';

class TrackProvider with ChangeNotifier {
  List<Map<String, dynamic>> _tracks = [];
  bool _isLoading = false;

  List<Map<String, dynamic>> get tracks => _tracks;
  bool get isLoading => _isLoading;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  LocalStorageService? _storageServiceInstance;
  LocalStorageService get _storageService => _storageServiceInstance ??= LocalStorageService();

  Future<void> fetchDailyTracks(String userId, DateTime date) async {
    _isLoading = true;
    notifyListeners();

    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final snapshot = await _firestore
          .collection('food_log')
          .where('user_id', isEqualTo: userId)
          .where('created_at', isGreaterThanOrEqualTo: startOfDay)
          .where('created_at', isLessThan: endOfDay)
          .orderBy('created_at', descending: true)
          .get();

      _tracks = snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint("Error fetching tracks: $e");
    }
  }
  Future<void> addManualTrack({
    required String userId,
    required String foodName,
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
    File? imageFile,
  }) async {
    String? imageUrl;
    
    if (imageFile != null) {
      // Save locally only
      imageUrl = await _storageService.saveImageLocally(imageFile, 'food_images');
    }

    final newTrack = {
      'user_id': userId,
      'food_name': foodName,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'image_url': imageUrl,
      'serving_count': 1,
      'created_at': FieldValue.serverTimestamp(),
    };

    await _firestore.collection('food_log').add(newTrack);
    await fetchDailyTracks(userId, DateTime.now());
  }

  Future<void> deleteTrack(String userId, String trackId) async {
    await _firestore.collection('food_log').doc(trackId).delete();
    await fetchDailyTracks(userId, DateTime.now());
  }

  Map<String, double> getDailyTotal() {
    double calories = 0;
    double protein = 0;
    double fat = 0;
    double carbs = 0;

    for (var track in _tracks) {
      calories += (track['calories'] ?? 0);
      protein += (track['protein'] ?? 0);
      fat += (track['fat'] ?? 0);
      carbs += (track['carbs'] ?? 0);
    }

    return {
      'calories': calories,
      'protein': protein,
      'fat': fat,
      'carbs': carbs,
    };
  }
}
