import 'package:flutter/services.dart'; // Keyboard
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/movie.dart';
import '../widgets/cached_image.dart';
import '../widgets/parallax_backdrop.dart';
import '../widgets/cast_list.dart';
import '../services/playback_service.dart';
import '../services/watch_state_service.dart';
import '../services/library_service.dart'; // Need LibraryService
import '../services/tmdb_service.dart';
import '../widgets/manual_search_dialog.dart';
import '../models/media_item.dart'; // MediaType

class MovieDetailScreen extends StatefulWidget {
  final Movie movie;

  const MovieDetailScreen({super.key, required this.movie});

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): () {
          context.read<PlaybackService>().playVideo(widget.movie.path);
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: Theme.of(
            context,
          ).scaffoldBackgroundColor, // Ensure base color
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: const BackButton(),
          ),
          body: Stack(
            children: [
              // Layer 0: Parallax Backdrop
              ParallaxBackdrop(
                scrollController: _scrollController,
                path: widget.movie.backdropPath ?? widget.movie.posterPath,
                tmdbId: widget.movie.tmdbId,
                type: 'movie',
              ),

              // Layer 1: Content
              SingleChildScrollView(
                controller: _scrollController,
                child: Column(
                  children: [
                    // Spacer for Backdrop visibility
                    const SizedBox(height: 300),

                    // Content starts here
                    Container(
                      // Gradient fade from transparent to solid background
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Theme.of(context).scaffoldBackgroundColor,
                            Theme.of(context).scaffoldBackgroundColor,
                          ],
                          stops: const [0.0, 0.2, 1.0],
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Column(
                          children: [
                            // Header Row (Poster + Title)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                SizedBox(
                                  width: 140,
                                  height: 210,
                                  child: Card(
                                    elevation: 12,
                                    shadowColor: Colors.black54,
                                    child: CachedImage(
                                      path: widget.movie.posterPath,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 24),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Text(
                                        widget.movie.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .displayMedium
                                            ?.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              shadows: [
                                                const Shadow(
                                                  offset: Offset(0, 2),
                                                  blurRadius: 4,
                                                  color: Colors.black,
                                                ),
                                              ],
                                            ),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          if (widget.movie.year != null)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.white12,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                                border: Border.all(
                                                  color: Colors.white24,
                                                ),
                                              ),
                                              child: Text(
                                                '${widget.movie.year}',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          const SizedBox(width: 12),
                                          if (widget.movie.rating != null)
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.star,
                                                  color: Colors.amber,
                                                  size: 20,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '${widget.movie.rating?.toStringAsFixed(1)}',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 16,
                                                  ),
                                                ),
                                              ],
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 32),

                            // Actions
                            Row(
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () {
                                    context.read<PlaybackService>().playVideo(
                                      widget.movie.path,
                                    );
                                  },
                                  icon: const Icon(Icons.play_arrow),
                                  label: const Text('Play'),
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 32,
                                      vertical: 20,
                                    ),
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.black,
                                  ),
                                ),
                                const SizedBox(width: 16),

                                // More Actions
                                MenuAnchor(
                                  builder: (context, controller, child) {
                                    return OutlinedButton.icon(
                                      onPressed: () {
                                        if (controller.isOpen) {
                                          controller.close();
                                        } else {
                                          controller.open();
                                        }
                                      },
                                      icon: const Icon(Icons.more_horiz),
                                      label: const Text("More"),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24,
                                          vertical: 20,
                                        ),
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(
                                          color: Colors.white30,
                                        ),
                                      ),
                                    );
                                  },
                                  menuChildren: [
                                    MenuItemButton(
                                      child: const Text('Open with...'),
                                      onPressed: () => context
                                          .read<PlaybackService>()
                                          .openWith(widget.movie.path),
                                    ),
                                    MenuItemButton(
                                      child: const Text('Select Player...'),
                                      onPressed: () => context
                                          .read<PlaybackService>()
                                          .pickPlayer(widget.movie.path),
                                    ),
                                    MenuItemButton(
                                      child: const Text('Fix Match...'),
                                      onPressed: () async {
                                        final result =
                                            await showDialog<
                                              Map<String, dynamic>
                                            >(
                                              context: context,
                                              builder: (_) =>
                                                  ManualSearchDialog(
                                                    initialQuery:
                                                        widget.movie.title,
                                                    type: MediaType.movie,
                                                  ),
                                            );

                                        if (result != null && context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Updating metadata...',
                                              ),
                                            ),
                                          );

                                          try {
                                            final tmdbId = result['id'];
                                            final dummy = Movie(
                                              path: '',
                                              title: '',
                                              tmdbId: tmdbId,
                                            );

                                            final fullData = await context
                                                .read<TmdbService>()
                                                .getMovieMetadata(dummy);

                                            if (fullData != null &&
                                                context.mounted) {
                                              await context
                                                  .read<LibraryService>()
                                                  .updateMovieMetadata(
                                                    widget.movie,
                                                    fullData,
                                                  );

                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Metadata updated!',
                                                  ),
                                                ),
                                              );
                                              // if (context.mounted) Navigator.pop(context); // Already popped dialog
                                            }
                                          } catch (e) {
                                            debugPrint("Update error: $e");
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'Update failed: $e',
                                                  ),
                                                ),
                                              );
                                            }
                                          }
                                        }
                                      },
                                    ),
                                  ],
                                ),

                                const SizedBox(width: 16),

                                // Watch Toggle
                                Consumer<WatchStateService>(
                                  builder: (context, watchState, _) {
                                    final isWatched = watchState.isWatched(
                                      widget.movie.path,
                                    );
                                    return IconButton.filledTonal(
                                      icon: Icon(
                                        isWatched
                                            ? Icons.check
                                            : Icons.check_circle_outline,
                                      ),
                                      tooltip: isWatched
                                          ? 'Mark as Unwatched'
                                          : 'Mark as Watched',
                                      style: IconButton.styleFrom(
                                        backgroundColor: isWatched
                                            ? Colors.green.withOpacity(0.2)
                                            : Colors.white10,
                                        foregroundColor: isWatched
                                            ? Colors.green
                                            : Colors.white,
                                        padding: const EdgeInsets.all(16),
                                      ),
                                      onPressed: () => watchState.toggleWatched(
                                        widget.movie.path,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),

                            // Overview
                            SizedBox(
                              width: double.infinity,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Overview",
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    widget.movie.overview ??
                                        "No overview available.",
                                    style: Theme.of(context).textTheme.bodyLarge
                                        ?.copyWith(
                                          height: 1.6,
                                          color: Colors.white70,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 32),
                            CastList(cast: widget.movie.cast),
                            const SizedBox(height: 64), // Bottom padding
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
