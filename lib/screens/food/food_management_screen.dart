import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile/providers/food_provider.dart';
import 'package:mobile/data/models/models.dart';

class FoodManagementScreen extends StatefulWidget {
  const FoodManagementScreen({super.key});

  @override
  State<FoodManagementScreen> createState() => _FoodManagementScreenState();
}

class _FoodManagementScreenState extends State<FoodManagementScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<FoodProvider>(context, listen: false).fetchFoods();
    });
  }

  @override
  Widget build(BuildContext context) {
    final foodProvider = Provider.of<FoodProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Manage Food', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(15.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search food...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                foodProvider.fetchFoods(query: value);
              },
            ),
          ),
          Expanded(
            child: foodProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    itemCount: foodProvider.foods.length,
                    itemBuilder: (context, index) {
                      final food = foodProvider.foods[index];
                      return _buildFoodCard(food);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showFoodForm(),
        backgroundColor: const Color(0xFF673AB7),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildFoodCard(FoodModel food) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(10),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: food.imageUrl != null && food.imageUrl!.isNotEmpty
                ? Image.network(
                    food.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.restaurant_menu_rounded, color: Colors.grey),
                  )
                : const Icon(Icons.restaurant_menu_rounded, color: Colors.grey),
          ),
        ),
        title: Text(food.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${food.calories.round()} kcal | ${food.category}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: Colors.blue),
              onPressed: () => _showFoodForm(food: food),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _confirmDelete(food),
            ),
          ],
        ),
      ),
    );
  }

  void _showFoodForm({FoodModel? food}) {
    final nameController = TextEditingController(text: food?.name);
    final calController = TextEditingController(text: food?.calories.toString());
    final protController = TextEditingController(text: food?.protein.toString());
    final fatController = TextEditingController(text: food?.fat.toString());
    final carbsController = TextEditingController(text: food?.carbs.toString());
    final catController = TextEditingController(text: food?.category);
    final imgController = TextEditingController(text: food?.imageUrl);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20, right: 20, top: 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(food == null ? 'Add New Food' : 'Edit Food', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              _buildFormInput('Food Name', nameController),
              _buildFormInput('Image URL', imgController),
              Row(
                children: [
                  Expanded(child: _buildFormInput('Calories', calController, type: TextInputType.number)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildFormInput('Category', catController)),
                ],
              ),
              Row(
                children: [
                  Expanded(child: _buildFormInput('Protein', protController, type: TextInputType.number)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildFormInput('Fat', fatController, type: TextInputType.number)),
                  const SizedBox(width: 10),
                  Expanded(child: _buildFormInput('Carbs', carbsController, type: TextInputType.number)),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    final newFood = FoodModel(
                      id: food?.id ?? '',
                      name: nameController.text,
                      calories: double.tryParse(calController.text) ?? 0,
                      protein: double.tryParse(protController.text) ?? 0,
                      fat: double.tryParse(fatController.text) ?? 0,
                      carbs: double.tryParse(carbsController.text) ?? 0,
                      category: catController.text,
                      imageUrl: imgController.text.isNotEmpty ? imgController.text : null,
                    );

                    if (food == null) {
                      Provider.of<FoodProvider>(context, listen: false).addFood(newFood);
                    } else {
                      Provider.of<FoodProvider>(context, listen: false).updateFood(food.id, newFood);
                    }
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF673AB7),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  child: const Text('Save Food', style: TextStyle(color: Colors.white)),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormInput(String label, TextEditingController controller, {TextInputType type = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextField(
        controller: controller,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  void _confirmDelete(FoodModel food) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Food?'),
        content: Text('Are you sure you want to delete ${food.name}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Provider.of<FoodProvider>(context, listen: false).deleteFood(food.id);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
