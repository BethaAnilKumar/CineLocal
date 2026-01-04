import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/library_service.dart';
import '../models/media_item.dart';
import '../models/movie.dart';
import '../models/tv_show.dart';
import 'settings_screen.dart';
import 'movie_detail_screen.dart';
import 'tv_detail_screen.dart';
import '../widgets/media_card.dart';

enum SortOption { titleAz, yearNewOld, yearOldNew }

enum LibraryFilter { all, movies, tvShows }

class HomeScreen extends StatefulWidget {
  final LibraryFilter filter;

  const HomeScreen({super.key, this.filter = LibraryFilter.all});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _searchQuery = '';
  SortOption _sortOption = SortOption.titleAz;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _getTitle(),
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.0,
            color: Colors.white,
          ),
        ),
        centerTitle: false,
        titleSpacing: 24,
        toolbarHeight: 80,
        backgroundColor: Colors.transparent,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Search Library...',
                        hintStyle: TextStyle(color: Colors.white38),
                        prefixIcon: Icon(Icons.search, color: Colors.white54),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        isDense: true,
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<SortOption>(
                      value: _sortOption,
                      dropdownColor: const Color(0xFF1C1C1E),
                      icon: const Icon(Icons.sort, color: Colors.white70),
                      style: const TextStyle(color: Colors.white),
                      items: const [
                        DropdownMenuItem(
                          value: SortOption.titleAz,
                          child: Text('A-Z'),
                        ),
                        DropdownMenuItem(
                          value: SortOption.yearNewOld,
                          child: Text('Year (New)'),
                        ),
                        DropdownMenuItem(
                          value: SortOption.yearOldNew,
                          child: Text('Year (Old)'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _sortOption = val);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 24.0),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: Colors.white70,
                  ),
                  tooltip: 'Refresh Library',
                  onPressed: () {
                    context.read<LibraryService>().refreshLibrary();
                  },
                ),
                IconButton(
                  icon: const Icon(
                    Icons.settings_rounded,
                    color: Colors.white70,
                  ),
                  tooltip: 'Settings',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      body: Consumer<LibraryService>(
        builder: (context, library, child) {
          if (library.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (library.movies.isEmpty && library.shows.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.movie_filter, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('Library is empty'),
                  TextButton(
                    onPressed: () {
                      // Navigate to settings? Or just rescan call if folders exist?
                      // If no folders, prompt user to add folders.
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      );
                    },
                    child: const Text('Configure Folders'),
                  ),
                ],
              ),
            );
          }

          // Filter and Sort
          List<MediaItem> allItems = [];
          switch (widget.filter) {
            case LibraryFilter.movies:
              allItems = [...library.movies];
              break;
            case LibraryFilter.tvShows:
              allItems = [...library.shows];
              break;
            case LibraryFilter.all:
              allItems = [...library.movies, ...library.shows];
              break;
          }

          if (_searchQuery.isNotEmpty) {
            final q = _searchQuery.toLowerCase();
            allItems = allItems
                .where((i) => i.title.toLowerCase().contains(q))
                .toList();
          }

          allItems.sort((a, b) {
            switch (_sortOption) {
              case SortOption.titleAz:
                return a.title.toLowerCase().compareTo(b.title.toLowerCase());
              case SortOption.yearNewOld:
                return (b.year ?? 0).compareTo(a.year ?? 0);
              case SortOption.yearOldNew:
                return (a.year ?? 0).compareTo(b.year ?? 0);
            }
          });

          if (allItems.isEmpty) {
            return Center(
              child: Text('No ${_getTitle().toLowerCase()} found.'),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              childAspectRatio: 2 / 3,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: allItems.length,
            itemBuilder: (context, index) {
              final item = allItems[index]; // Can be Movie or TVShow

              return MediaCard(
                item: item,
                onTap: () {
                  if (item is Movie) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MovieDetailScreen(movie: item),
                      ),
                    );
                  } else if (item is TVShow) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TVDetailScreen(show: item),
                      ),
                    );
                  }
                },
              );
            },
          );
        },
      ),
    );
  }

  String _getTitle() {
    switch (widget.filter) {
      case LibraryFilter.movies:
        return 'Movies';
      case LibraryFilter.tvShows:
        return 'TV Shows';
      case LibraryFilter.all:
        return 'Cine Local';
    }
  }
}
