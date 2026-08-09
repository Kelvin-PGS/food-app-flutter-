import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile/providers/auth_provider.dart';
import 'package:mobile/screens/home/home_screen.dart';
import 'package:mobile/screens/coach/coach_screen.dart';
import 'package:mobile/screens/track/track_screen.dart';
import 'package:mobile/screens/profile/profile_screen.dart';

class MainWrapper extends StatefulWidget {
  const MainWrapper({super.key});

  @override
  State<MainWrapper> createState() => _MainWrapperState();
}

class _MainWrapperState extends State<MainWrapper> {
  int _selectedIndex = 0;
  final Set<int> _visitedIndexes = {0}; // Only Home is visited by default
  
  Widget _getScreen(int index) {
    switch (index) {
      case 0: return HomeScreen(onSelectTab: (idx) => setState(() {
        _selectedIndex = idx;
        _visitedIndexes.add(idx);
      }));
      case 1: return const CoachScreen();
      case 2: return const TrackScreen();
      case 3: return const ProfileScreen();
      default: return const HomeScreen();
    }
  }

  String _getTitle() {
    switch (_selectedIndex) {
      case 0: return 'Healthy Food App';
      case 1: return 'AI Health Coach';
      case 2: return 'Food Tracking';
      case 3: return 'My Profile';
      default: return 'Food App';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getTitle(), style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: false,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Provider.of<AuthProvider>(context, listen: false).logout();
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: List.generate(4, (index) {
          if (_visitedIndexes.contains(index)) {
            return _getScreen(index);
          }
          return Container(); // Empty placeholder until visited
        }),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) => setState(() {
            _selectedIndex = index;
            _visitedIndexes.add(index);
          }),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF4CAF50),
          unselectedItemColor: Colors.grey,
          showUnselectedLabels: true,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.psychology_rounded),
              label: 'AI Coach',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.track_changes_rounded),
              label: 'Track',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
