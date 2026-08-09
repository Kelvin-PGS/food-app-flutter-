import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile/data/models/models.dart';

class FoodProvider with ChangeNotifier {
  List<FoodModel> _foods = [];
  bool _isLoading = false;

  List<FoodModel> get foods => _foods;
  bool get isLoading => _isLoading;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> fetchFoods({String? query}) async {
    _isLoading = true;
    notifyListeners();

    try {
      Query foodsQuery = _firestore.collection('foods');
      
      if (query != null && query.isNotEmpty) {
        String lowerQuery = query.toLowerCase();
        foodsQuery = foodsQuery
            .where('search_name', isGreaterThanOrEqualTo: lowerQuery)
            .where('search_name', isLessThanOrEqualTo: '$lowerQuery\uf8ff');
      }

      final snapshot = await foodsQuery.get();
      _foods = snapshot.docs.map((doc) => FoodModel.fromFirestore(doc)).toList();
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint("Error fetching foods: $e");
    }
  }

  Future<void> addFood(FoodModel food) async {
    await _firestore.collection('foods').add(food.toFirestore());
    await fetchFoods();
  }

  Future<void> updateFood(String id, FoodModel food) async {
    await _firestore.collection('foods').doc(id).update(food.toFirestore());
    await fetchFoods();
  }

  Future<void> deleteFood(String id) async {
    await _firestore.collection('foods').doc(id).delete();
    await fetchFoods();
  }

  Future<void> seedInitialData() async {
    final List<Map<String, dynamic>> initialFoods = [
      {
        'name': 'Avocado',
        'calories': 160.0,
        'protein': 2.0,
        'fat': 15.0,
        'carbs': 9.0,
        'category': 'Fruit',
        'image_url': 'https://images.unsplash.com/photo-1523049673857-eb18f1d7b578?w=500&q=80',
      },
      {
        'name': 'Grilled Chicken Breast',
        'calories': 165.0,
        'protein': 31.0,
        'fat': 3.6,
        'carbs': 0.0,
        'category': 'Protein',
        'image_url': 'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?w=500&q=80',
      },
      {
        'name': 'Salmon',
        'calories': 208.0,
        'protein': 20.0,
        'fat': 13.0,
        'carbs': 0.0,
        'category': 'Protein',
        'image_url': 'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?w=500&q=80',
      },
      {
        'name': 'Quinoa',
        'calories': 120.0,
        'protein': 4.4,
        'fat': 1.9,
        'carbs': 21.3,
        'category': 'Grain',
        'image_url': 'https://images.unsplash.com/photo-1586201375761-83865001e31c?w=500&q=80',
      },
      {
        'name': 'Almonds',
        'calories': 579.0,
        'protein': 21.0,
        'fat': 49.0,
        'carbs': 22.0,
        'category': 'Nut',
        'image_url': 'https://images.unsplash.com/photo-1508061253366-f7da158b6d46?w=500&q=80',
      },
    ];

    for (var foodData in initialFoods) {
      foodData['search_name'] = foodData['name'].toString().toLowerCase();
      await _firestore.collection('foods').add(foodData);
    }
    await fetchFoods();
  }
}
