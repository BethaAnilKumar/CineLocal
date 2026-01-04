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

  // 0: Home (All)
  // 1: Movies
  // 2: TV Shows
  // 3: Settings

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
                  // 0: Home (All)
                  Navigator(
                    key: const ValueKey('HomeNavigator'),
                    onGenerateRoute: (settings) {
                      return MaterialPageRoute(
                        builder: (_) => HomeScreen(filter: LibraryFilter.all),
                      );
                    },
                  ),
                  // 1: Movies
                  Navigator(
                    key: const ValueKey('MoviesNavigator'),
                    onGenerateRoute: (settings) {
                      return MaterialPageRoute(
                        builder: (_) =>
                            HomeScreen(filter: LibraryFilter.movies),
                      );
                    },
                  ),
                  // 2: TV Shows
                  Navigator(
                    key: const ValueKey('ShowsNavigator'),
                    onGenerateRoute: (settings) {
                      return MaterialPageRoute(
                        builder: (_) =>
                            HomeScreen(filter: LibraryFilter.tvShows),
                      );
                    },
                  ),
                  // 3: Settings
                  const SettingsScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
