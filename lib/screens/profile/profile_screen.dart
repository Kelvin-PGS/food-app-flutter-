import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile/providers/auth_provider.dart';
import 'package:mobile/providers/ai_provider.dart';
import 'package:mobile/screens/profile/edit_profile_screen.dart';
import 'package:image_picker/image_picker.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _pickImage(BuildContext context) async {
    final picker = ImagePicker();
    
    try {
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        final file = File(pickedFile.path);
        if (context.mounted) {
          await Provider.of<AuthProvider>(context, listen: false).updateProfileImage(file);
        }
      } else {
        // Handle lost data (important for Android/MIUI)
        final LostDataResponse response = await picker.retrieveLostData();
        if (response.file != null && context.mounted) {
          await Provider.of<AuthProvider>(context, listen: false).updateProfileImage(File(response.file!.path));
        }
      }
    } catch (e) {
      debugPrint("Error picking image: $e");
      if (e.toString().contains("already_active")) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Image picker is already opening. Please wait.")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final aiProvider = Provider.of<AIProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: authProvider.isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(25.0),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  // Avatar
                  Center(
                    child: GestureDetector(
                      onTap: () => _pickImage(context),
                      child: Stack(
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black12,
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: (user?.imageUrl != null && user!.imageUrl!.isNotEmpty)
                                ? (user.imageUrl!.startsWith('http')
                                    ? Image.network(
                                        user.imageUrl!,
                                        key: ValueKey(user.imageUrl), // Force refresh
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) =>
                                            const Icon(Icons.person_rounded, color: Colors.grey, size: 50),
                                        loadingBuilder: (context, child, loadingProgress) {
                                          if (loadingProgress == null) return child;
                                          return const Center(child: CircularProgressIndicator());
                                        },
                                      )
                                    : Image.file(
                                        File(user.imageUrl!),
                                        key: ValueKey(user.imageUrl), // Force refresh
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) =>
                                            const Icon(Icons.person_rounded, color: Colors.grey, size: 50),
                                      ))
                                : const Icon(Icons.person_rounded, color: Colors.grey, size: 50),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Color(0xFF673AB7),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Name & Email
                  Text(
                    user?.displayName ?? 'User',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    user?.email ?? 'user@email.com',
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 40),

                  // Stats Grid
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildStatCard('Weight', '${user?.weight ?? 0} kg'),
                      _buildStatCard('Height', '${user?.height ?? 0} cm'),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildStatCard('Gender', user?.gender ?? 'Unknown', width: 120),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildStatCard('Activity', user?.formattedActivity ?? 'Moderate', width: 200),
                    ],
                  ),
                  
                  const SizedBox(height: 50),

                  // Buttons
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: OutlinedButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFEDE7F6)),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      ),
                      child: const Text(
                        'Edit Profile',
                        style: TextStyle(color: Color(0xFF673AB7), fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: () => Provider.of<AuthProvider>(context, listen: false).logout(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF5252), // Red Logout
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Logout',
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 40),
                  const Divider(),
                  const SizedBox(height: 20),
                  
                  // Maintenance Tools (Admin Section)
                  const Text('Maintenance Tools', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 10),
                  ListTile(
                    leading: const Icon(Icons.delete_forever_rounded, color: Colors.orange),
                    title: const Text('Clear AI Model'),
                    subtitle: Text(aiProvider.isModelLoaded ? 'Model currently loaded' : 'Remove local GGUF file'),
                    onTap: () => _clearAIModel(context, aiProvider),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildStatCard(String label, String value, {double? width}) {
    return Container(
      width: width ?? 150,
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
          const SizedBox(height: 5),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _clearAIModel(BuildContext context, AIProvider aiProvider) async {
    await aiProvider.clearModel();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('AI Model cleared from storage.')));
  }
}
