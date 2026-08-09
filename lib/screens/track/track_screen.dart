import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile/providers/auth_provider.dart';
import 'package:mobile/providers/track_provider.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

class TrackScreen extends StatefulWidget {
  const TrackScreen({super.key});

  @override
  State<TrackScreen> createState() => _TrackScreenState();
}

class _TrackScreenState extends State<TrackScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = Provider.of<AuthProvider>(context, listen: false).user?.id;
      if (userId != null) {
        Provider.of<TrackProvider>(context, listen: false).fetchDailyTracks(userId, _selectedDate);
      }
    });
  }

  void _changeDate(int days) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: days));
    });
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final trackProvider = Provider.of<TrackProvider>(context);
    final tracks = trackProvider.tracks;
    final userId = Provider.of<AuthProvider>(context).user?.id;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Column(
          children: [
            // Date Navigation Header
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20.0, horizontal: 10.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 36),
                    onPressed: () => _changeDate(-1),
                  ),
                  Column(
                    children: [
                      const Text(
                        'Your Food Today',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        DateFormat('EEEE, dd MMM yyyy').format(_selectedDate),
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded, size: 36),
                    onPressed: () => _changeDate(1),
                  ),
                ],
              ),
            ),

            Expanded(
              child: trackProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : tracks.isEmpty
                  ? const Center(
                      child: Text(
                        'No food recorded today',
                        style: TextStyle(color: Colors.grey, fontSize: 18),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: tracks.length,
                      itemBuilder: (context, index) {
                        final track = tracks[index];
                        return _buildTrackCard(track, userId);
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddFoodDialog(context, userId),
        backgroundColor: const Color(0xFFE8F5E9),
        elevation: 2,
        child: const Icon(Icons.add_rounded, color: Color(0xFF4CAF50), size: 32),
      ),
    );
  }

  void _showToast(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(isError ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: const TextStyle(fontWeight: FontWeight.bold))),
          ],
        ),
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF673AB7),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showAddFoodDialog(BuildContext context, String? userId) {
    if (userId == null) return;

    final nameController = TextEditingController();
    final calController = TextEditingController();
    final protController = TextEditingController();
    final carbController = TextEditingController();
    final fatController = TextEditingController();
    File? selectedFile;
    String? nameError;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          child: Padding(
            padding: const EdgeInsets.all(25.0),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Add Food',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: 20),
                  
                  // Image Box
                  GestureDetector(
                    onTap: () async {
                      final picker = ImagePicker();
                      try {
                        final picked = await picker.pickImage(
                          source: ImageSource.gallery,
                          maxWidth: 1024,
                          maxHeight: 1024,
                          imageQuality: 85,
                        );
                        
                        if (picked != null) {
                          setDialogState(() {
                            selectedFile = File(picked.path);
                          });
                        } else {
                          final LostDataResponse response = await picker.retrieveLostData();
                          if (response.file != null) {
                            setDialogState(() {
                              selectedFile = File(response.file!.path);
                            });
                          }
                        }
                      } catch (e) {
                        debugPrint("Error picking food image: $e");
                      }
                    },
                    child: Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(15),
                        image: selectedFile != null ? DecorationImage(
                          image: FileImage(selectedFile!),
                          fit: BoxFit.cover,
                        ) : null,
                      ),
                      child: selectedFile == null ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.camera_alt_rounded, color: Colors.grey, size: 40),
                            SizedBox(height: 10),
                            Text('Tap to add image', style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ) : null,
                    ),
                  ),
                  const SizedBox(height: 10),

                  _buildUnderlinedInput('Food Name', nameController, errorText: nameError),
                  _buildUnderlinedInput('Calories', calController, type: TextInputType.number),
                  _buildUnderlinedInput('Protein', protController, type: TextInputType.number),
                  _buildUnderlinedInput('Carbs', carbController, type: TextInputType.number),
                  _buildUnderlinedInput('Fat', fatController, type: TextInputType.number),

                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel', style: TextStyle(color: Colors.deepPurple, fontSize: 16)),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () async {
                          if (nameController.text.isEmpty) {
                            setDialogState(() {
                              nameError = 'Food name is required';
                            });
                            return;
                          }

                          // Show loading overlay
                          showDialog(
                            context: context, 
                            barrierDismissible: false, 
                            builder: (_) => const Center(child: CircularProgressIndicator())
                          );
                          
                          try {
                            await Provider.of<TrackProvider>(context, listen: false).addManualTrack(
                              userId: userId,
                              foodName: nameController.text,
                              calories: double.tryParse(calController.text) ?? 0,
                              protein: double.tryParse(protController.text) ?? 0,
                              carbs: double.tryParse(carbController.text) ?? 0,
                              fat: double.tryParse(fatController.text) ?? 0,
                              imageFile: selectedFile,
                            );
                            
                            if (mounted) {
                              Navigator.pop(context); // Close loading
                              Navigator.pop(context); // Close add form
                              _showToast('Food logged successfully!');
                            }
                          } catch (e) {
                            Navigator.pop(context); // Close loading
                            _showToast('Failed to log food: $e', isError: true);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.deepPurple,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                            side: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                        child: const Text('Add', style: TextStyle(fontSize: 16)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnderlinedInput(String label, TextEditingController controller, {TextInputType type = TextInputType.text, String? errorText}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: type,
        onChanged: (_) {
          // Could add real-time validation here if needed
        },
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          labelStyle: const TextStyle(color: Colors.grey),
          enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
          focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.deepPurple)),
          errorBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.redAccent)),
        ),
      ),
    );
  }

  Widget _buildTrackCard(Map<String, dynamic> track, String? userId) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: track['image_url'] != null && track['image_url'].toString().isNotEmpty
                ? (track['image_url'].toString().startsWith('http')
                    ? Image.network(
                        track['image_url'],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.restaurant_rounded, color: Colors.grey),
                      )
                    : Image.file(
                        File(track['image_url']),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.restaurant_rounded, color: Colors.grey),
                      ))
                : const Icon(Icons.restaurant_rounded, color: Colors.grey),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(track['food_name'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('P:${track['protein']} F:${track['fat']} C:${track['carbs']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${track['calories']} kcal', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                onPressed: () {
                  if (userId != null) {
                    Provider.of<TrackProvider>(context, listen: false).deleteTrack(userId, track['id']);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
