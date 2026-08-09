import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile/providers/auth_provider.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  String _gender = 'male';
  String _activityLevel = 'moderate';
  
  // Validation state
  String? _ageError;
  String? _weightError;
  String? _heightError;

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user != null) {
      _ageController.text = user.age.toString();
      _weightController.text = user.weight.toString();
      _heightController.text = user.height.toString();
      _gender = user.gender.isNotEmpty ? user.gender : 'male';
      _activityLevel = user.activityLevel.isNotEmpty ? user.activityLevel : 'moderate';
    }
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

  bool _validate() {
    bool isValid = true;
    setState(() {
      _ageError = _ageController.text.isEmpty ? 'Age is required' : null;
      _weightError = _weightController.text.isEmpty ? 'Weight is required' : null;
      _heightError = _heightController.text.isEmpty ? 'Height is required' : null;
      
      if (_ageError != null || _weightError != null || _heightError != null) {
        isValid = false;
      }
    });
    return isValid;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Edit Profile', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: authProvider.isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(25.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildField('Age', _ageController, 'Enter age', TextInputType.number, _ageError),
                _buildField('Weight (kg)', _weightController, 'Enter weight', TextInputType.number, _weightError),
                _buildField('Height (cm)', _heightController, 'Enter height', TextInputType.number, _heightError),
                
                const Text('Gender', style: TextStyle(fontSize: 16, color: Colors.grey)),
                const SizedBox(height: 10),
                _buildDropdown(['male', 'female'], _gender, (val) => setState(() => _gender = val!)),
                const SizedBox(height: 25),
                
                const Text('Activity Level', style: TextStyle(fontSize: 16, color: Colors.grey)),
                const SizedBox(height: 10),
                _buildDropdown(['sedentary', 'moderate', 'active', 'very active'], _activityLevel, (val) => setState(() => _activityLevel = val!)),
                
                const SizedBox(height: 50),
                
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (!_validate()) {
                        _showToast('Please fix the errors in the form', isError: true);
                        return;
                      }

                      try {
                        await authProvider.updateUserProfile(
                          age: int.tryParse(_ageController.text) ?? 0,
                          weight: double.tryParse(_weightController.text) ?? 0,
                          height: double.tryParse(_heightController.text) ?? 0,
                          gender: _gender,
                          activityLevel: _activityLevel,
                        );
                        _showToast('Profile updated successfully!');
                        if (mounted) Navigator.pop(context);
                      } catch (e) {
                        _showToast('Failed to update profile: $e', isError: true);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF673AB7),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    child: const Text('Save Changes', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildField(String label, TextEditingController controller, String hint, TextInputType type, String? errorText) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 25.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 16, color: Colors.grey)),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            keyboardType: type,
            onChanged: (_) {
              if (errorText != null) setState(() => _validate());
            },
            decoration: InputDecoration(
              hintText: hint,
              errorText: errorText,
              filled: true,
              fillColor: const Color(0xFFF5F5F5),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: Color(0xFF673AB7), width: 1),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: Colors.redAccent, width: 1),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown(List<String> items, String current, Function(String?) onChanged) {
    final value = items.contains(current) ? current : items.first;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(15),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
