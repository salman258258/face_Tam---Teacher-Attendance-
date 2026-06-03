import 'package:face_tam/screen/home_screen.dart';
import 'package:face_tam/screen/history_screen.dart';
import 'package:face_tam/screen/profile_screen.dart';
import 'package:flutter/material.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    HomeScreen(),
    HistoryScreen(),
    ProfileScreen(),
  ];

  Widget navIcon(String path, {required bool active}) {
    return Image.asset(
      path,
      width: 24,
      height: 24,
      color: active ? const Color(0xFF11680D) : Colors.grey.shade400,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        showUnselectedLabels: true,
        selectedItemColor: const Color(0xFF11680D),
        unselectedItemColor: Colors.grey.shade400,

        items: [
          BottomNavigationBarItem(
            icon: navIcon('assets/icons/home.png', active: false),
            activeIcon: navIcon('assets/icons/home.png', active: true),
            label: 'Home',
          ),

          BottomNavigationBarItem(
            icon: navIcon('assets/icons/history.png', active: false),
            activeIcon: navIcon('assets/icons/history.png', active: true),
            label: 'History',
          ),

          BottomNavigationBarItem(
            icon: navIcon('assets/icons/profile.png', active: false),
            activeIcon: navIcon('assets/icons/profile.png', active: true),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}