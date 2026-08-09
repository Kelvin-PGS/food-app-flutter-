import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile/data/models/models.dart';
import 'package:mobile/core/services/local_storage_service.dart';

class AuthProvider with ChangeNotifier {
  UserModel? _user;
  bool _isLoading = false;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  LocalStorageService? _storageServiceInstance;
  LocalStorageService get _storageService => _storageServiceInstance ??= LocalStorageService();

  AuthProvider() {
    _checkCurrentUser();
  }

  void _checkCurrentUser() async {
    try {
      final firebaseUser = _auth.currentUser;
      if (firebaseUser != null) {
        await _fetchUserData(firebaseUser.uid);
      }
    } catch (e) {
      debugPrint("Error in _checkCurrentUser: $e");
    }
  }

  Future<void> _fetchUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        _user = UserModel.fromFirestore(doc);
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error fetching user data: $e");
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
      await _fetchUserData(credential.user!.uid);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<bool> register(
    String email, 
    String password, 
    int age, 
    double weight, 
    double height, 
    String gender, 
    String activityLevel
  ) async {
    _isLoading = true;
    notifyListeners();

    try {
      final credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      
      final newUser = UserModel(
        id: credential.user!.uid,
        email: email,
        age: age,
        weight: weight,
        height: height,
        gender: gender,
        activityLevel: activityLevel,
      );

      await _firestore.collection('users').doc(newUser.id).set(newUser.toFirestore());
      
      await _fetchUserData(credential.user!.uid);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateProfileImage(File file) async {
    if (_user == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      // 1. Save locally only
      final path = await _storageService.saveImageLocally(file, 'profiles');
      if (path != null) {
        // 2. Update Firestore with local path
        await _firestore.collection('users').doc(_user!.id).update({'image_url': path});
        // 3. Refresh local user
        await _fetchUserData(_user!.id);
      }
    } catch (e) {
      debugPrint("Error updating profile image: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateUserProfile({
    required int age,
    required double weight,
    required double height,
    required String gender,
    required String activityLevel,
  }) async {
    if (_user == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      final updatedData = {
        'age': age,
        'weight': weight,
        'height': height,
        'gender': gender,
        'activity_level': activityLevel,
      };

      await _firestore.collection('users').doc(_user!.id).update(updatedData);
      await _fetchUserData(_user!.id);
    } catch (e) {
      debugPrint("Error updating profile: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    _user = null;
    notifyListeners();
  }
}
