import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/library_service.dart';
import '../models/media_item.dart';
import '../models/movie.dart';
import '../models/tv_show.dart';
import 'settings_screen.dart';
import 'movie_detail_screen.dart';
import 'tv_detail_screen.dart';
import '../widgets/cached_image.dart';

enum SortOption { titleAz, yearNewOld, yearOldNew }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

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
        title: const Text('Cine Local'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Search Library...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 16),
                      filled: true,
                      fillColor: Colors.black12,
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                ),
                const SizedBox(width: 16),
                DropdownButton<SortOption>(
                  value: _sortOption,
                  dropdownColor: const Color(0xFF2C2C2C),
                  underline: Container(),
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
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<LibraryService>().refreshLibrary();
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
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
          List<MediaItem> allItems = [...library.movies, ...library.shows];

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

              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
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
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CachedImage(path: item.posterPath),
                      ),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [Colors.black87, Colors.transparent],
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(8, 24, 8, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (item.year != null)
                                Text(
                                  '${item.year}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.white70,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (item is TVShow)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.all(
                                Radius.circular(4),
                              ),
                            ),
                            child: Text(
                              "TV",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
