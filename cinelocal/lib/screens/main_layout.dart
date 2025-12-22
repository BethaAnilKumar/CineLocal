import 'package:flutter/material.dart';
import '../widgets/sidebar.dart';
import '../widgets/keyboard_handler.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _selectedIndex = 0;

  // Note: For "Files" we might just show a placeholder or a simple file browser in future.
  // For now, let's just have Home and Settings.
  // User Prompt: "Sidebar: Home, Library, Files, Settings".
  // "Library" and "Home" might be redundant or Home = Dashboard, Library = Grid?
  // Our HomeScreen IS the Library grid currently.
  // Let's map:
  // 0: Home (Library Grid)
  // 1: Files (Placeholder / Folder list?)
  // 2: Settings

  @override
  Widget build(BuildContext context) {
    return KeyboardHandler(
      onSearch: () {
        setState(() => _selectedIndex = 0);
      },
      child: Scaffold(
        body: Row(
          children: [
            Sidebar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
            ),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  Navigator(
                    key: const ValueKey('HomeNavigator'),
                    onGenerateRoute: (settings) {
                      return MaterialPageRoute(
                        builder: (_) => const HomeScreen(),
                      );
                    },
                  ), // 0
                  const Center(child: Text("Files View (Coming Soon)")), // 1
                  const SettingsScreen(), // 2
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
