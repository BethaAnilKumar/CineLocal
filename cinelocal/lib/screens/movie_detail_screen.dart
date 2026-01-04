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
    final size = MediaQuery.of(context).size;
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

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
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircleAvatar(
                backgroundColor: Colors.black45,
                child: const BackButton(color: Colors.white),
              ),
            ),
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
                    // Dynamic Spacer to reveal backdrop
                    SizedBox(height: size.height * 0.45),

                    // Content Gradient Overlay
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.center,
                          colors: [
                            Colors.transparent,
                            theme.scaffoldBackgroundColor,
                          ],
                          stops: const [0.0, 0.4],
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 48),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Poster & Title Row
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                // Poster
                                Container(
                                  width: 140,
                                  height: 210,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black54,
                                        blurRadius: 16,
                                        offset: Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: CachedImage(
                                      path: widget.movie.posterPath,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 20),
                                // Title & Quick Info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (widget.movie.logoPath != null)
                                        Container(
                                          constraints: const BoxConstraints(
                                            maxHeight: 100,
                                            maxWidth: 280,
                                          ),
                                          margin: const EdgeInsets.only(
                                            bottom: 12,
                                          ),
                                          child: CachedImage(
                                            path: widget.movie.logoPath,
                                            fit: BoxFit.contain,
                                            alignment: Alignment.centerLeft,
                                          ),
                                        )
                                      else
                                        Text(
                                          widget.movie.title,
                                          style: textTheme.headlineMedium
                                              ?.copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                height: 1.1,
                                                shadows: [
                                                  const Shadow(
                                                    blurRadius: 10,
                                                    color: Colors.black87,
                                                    offset: Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                        ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          if (widget.movie.year != null)
                                            _buildInfoChip(
                                              context,
                                              '${widget.movie.year}',
                                            ),
                                          if (widget.movie.year != null &&
                                              widget.movie.rating != null)
                                            const SizedBox(width: 8),
                                          if (widget.movie.rating != null)
                                            _buildInfoChip(
                                              context,
                                              widget.movie.rating!
                                                  .toStringAsFixed(1),
                                              icon: Icons.star_rounded,
                                              iconColor: Colors.amber,
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 32),

                            // 2. Action Buttons
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: FilledButton.icon(
                                    onPressed: () {
                                      context.read<PlaybackService>().playVideo(
                                        widget.movie.path,
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.play_arrow_rounded,
                                      size: 28,
                                    ),
                                    label: const Text(
                                      'Play',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      backgroundColor: Colors.white,
                                      foregroundColor: Colors.black,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),

                                // Watch Toggle
                                Consumer<WatchStateService>(
                                  builder: (context, watchState, _) {
                                    final isWatched = watchState.isWatched(
                                      widget.movie.path,
                                    );
                                    return IconButton.filledTonal(
                                      onPressed: () => watchState.toggleWatched(
                                        widget.movie.path,
                                      ),
                                      icon: Icon(
                                        isWatched
                                            ? Icons.check
                                            : Icons.add_rounded,
                                        size: 24,
                                      ),
                                      tooltip: isWatched
                                          ? 'Mark as Unwatched'
                                          : 'Mark as Watched',
                                      style: IconButton.styleFrom(
                                        padding: const EdgeInsets.all(16),
                                        backgroundColor: isWatched
                                            ? Colors.green.withOpacity(0.2)
                                            : Colors.white10,
                                        foregroundColor: isWatched
                                            ? Colors.green
                                            : Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 12),

                                // More Menu
                                MenuAnchor(
                                  builder: (context, controller, child) {
                                    return IconButton.filledTonal(
                                      onPressed: () {
                                        if (controller.isOpen) {
                                          controller.close();
                                        } else {
                                          controller.open();
                                        }
                                      },
                                      icon: const Icon(
                                        Icons.more_vert_rounded,
                                        size: 24,
                                      ),
                                      tooltip: 'More options',
                                      style: IconButton.styleFrom(
                                        padding: const EdgeInsets.all(16),
                                        backgroundColor: Colors.white10,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                  menuChildren: [
                                    MenuItemButton(
                                      leadingIcon: const Icon(
                                        Icons.open_in_new_rounded,
                                      ),
                                      child: const Text('Open with...'),
                                      onPressed: () => context
                                          .read<PlaybackService>()
                                          .openWith(widget.movie.path),
                                    ),
                                    MenuItemButton(
                                      leadingIcon: const Icon(
                                        Icons.video_settings_rounded,
                                      ),
                                      child: const Text('Select Player...'),
                                      onPressed: () => context
                                          .read<PlaybackService>()
                                          .pickPlayer(widget.movie.path),
                                    ),
                                    const PopupMenuDivider(),
                                    MenuItemButton(
                                      leadingIcon: const Icon(
                                        Icons.edit_rounded,
                                      ),
                                      child: const Text('Fix Match...'),
                                      onPressed: _openFixMatchDialog,
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            const SizedBox(height: 32),

                            // 3. Overview
                            if (widget.movie.overview != null &&
                                widget.movie.overview!.isNotEmpty) ...[
                              Text(
                                "Storyline",
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                widget.movie.overview!,
                                style: textTheme.bodyLarge?.copyWith(
                                  height: 1.6,
                                  color: Colors.grey[300],
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 32),
                            ],

                            // 4. Cast
                            if (widget.movie.cast.isNotEmpty) ...[
                              Text(
                                "Top Cast",
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 16),
                              CastList(cast: widget.movie.cast),
                              const SizedBox(height: 32),
                            ],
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

  Widget _buildInfoChip(
    BuildContext context,
    String label, {
    IconData? icon,
    Color? iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: iconColor ?? Colors.white70),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFixMatchDialog() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => ManualSearchDialog(
        initialQuery: widget.movie.title,
        type: MediaType.movie,
      ),
    );

    if (result != null && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Updating metadata...')));

      try {
        final tmdbId = result['id'];
        final dummy = Movie(path: '', title: '', tmdbId: tmdbId);

        final fullData = await context.read<TmdbService>().getMovieMetadata(
          dummy,
        );

        if (fullData != null && mounted) {
          await context.read<LibraryService>().updateMovieMetadata(
            widget.movie,
            fullData,
          );

          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Metadata updated!')));
          }
        }
      } catch (e) {
        debugPrint("Update error: $e");
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Update failed: $e')));
        }
      }
    }
  }
}
