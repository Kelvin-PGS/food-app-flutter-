import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String email;
  final int age;
  final double weight;
  final double height;
  final String gender;
  final String activityLevel;
  final String? imageUrl;

  String get formattedActivity {
    if (activityLevel.isEmpty) return '';
    return activityLevel.split('_').map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  String get displayName {
    if (email.isEmpty) return 'User';
    String prefix = email.split('@')[0];
    // Remove numbers and special characters, then capitalize
    prefix = prefix.replaceAll(RegExp(r'[0-9_\.]'), ' ').trim();
    if (prefix.isEmpty) return 'User';
    return prefix.split(' ').map((s) => s.isNotEmpty ? s[0].toUpperCase() + s.substring(1) : '').join(' ');
  }

  UserModel({
    required this.id,
    required this.email,
    required this.age,
    required this.weight,
    required this.height,
    required this.gender,
    required this.activityLevel,
    this.imageUrl,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return UserModel(
      id: doc.id,
      email: data['email']?.toString() ?? '',
      age: int.tryParse(data['age']?.toString() ?? '0') ?? 0,
      weight: double.tryParse(data['weight']?.toString() ?? '0') ?? 0.0,
      height: double.tryParse(data['height']?.toString() ?? '0') ?? 0.0,
      gender: data['gender']?.toString() ?? 'male',
      activityLevel: data['activity_level']?.toString() ?? data['activity']?.toString() ?? 'moderate',
      imageUrl: data['image_url']?.toString(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'age': age,
      'weight': weight,
      'height': height,
      'gender': gender,
      'activity_level': activityLevel,
      'image_url': imageUrl,
    };
  }
}

class FoodModel {
  final String id;
  final String name;
  final double calories;
  final double protein;
  final double fat;
  final double carbs;
  final String category;
  final String? imageUrl;

  FoodModel({
    required this.id,
    required this.name,
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.category,
    this.imageUrl,
  });

  factory FoodModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return FoodModel(
      id: doc.id,
      name: data['name']?.toString() ?? '',
      calories: double.tryParse(data['calories']?.toString() ?? '0') ?? 0.0,
      protein: double.tryParse(data['protein']?.toString() ?? '0') ?? 0.0,
      fat: double.tryParse(data['fat']?.toString() ?? '0') ?? 0.0,
      carbs: double.tryParse(data['carbs']?.toString() ?? '0') ?? 0.0,
      category: data['category']?.toString() ?? '',
      imageUrl: data['image_url']?.toString(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'calories': calories, 
      'protein': protein,
      'fat': fat,
      'carbs': carbs,
      'category': category,
      'image_url': imageUrl,
      'search_name': name.toLowerCase(),
    };
  }
}
