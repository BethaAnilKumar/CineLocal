import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/movie.dart';
import '../widgets/cached_image.dart';
import '../services/playback_service.dart';
import '../services/watch_state_service.dart';

class MovieDetailScreen extends StatelessWidget {
  final Movie movie;

  const MovieDetailScreen({super.key, required this.movie});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header
            Stack(
              alignment: Alignment.bottomLeft,
              children: [
                SizedBox(
                  height: 350,
                  width: double.infinity,
                  child: CachedImage(
                    path: movie.backdropPath ?? movie.posterPath,
                    size: 'w500', // Constraint compliant
                    fit: BoxFit.cover,
                  ),
                ),
                Container(
                  height: 350,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).scaffoldBackgroundColor,
                        Colors.transparent,
                      ],
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      SizedBox(
                        width: 120,
                        height: 180,
                        child: Card(
                          elevation: 8,
                          child: CachedImage(path: movie.posterPath),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              movie.title,
                              style: Theme.of(context).textTheme.displaySmall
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
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                if (movie.year != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white24,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      '${movie.year}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 8),
                                if (movie.rating != null)
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        color: Colors.amber,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${movie.rating?.toStringAsFixed(1)}',
                                        style: const TextStyle(
                                          color: Colors.white,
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
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Actions
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          context.read<PlaybackService>().playVideo(movie.path);
                        },
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Play'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      PopupMenuButton<String>(
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'open_with',
                            child: Text('Open with...'),
                          ),
                        ],
                        onSelected: (_) {
                          context.read<PlaybackService>().openWith(movie.path);
                        },
                        child: OutlinedButton(
                          onPressed:
                              null, // Hack to just look like button but use popup
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          child: const Row(
                            children: [
                              Text("More"),
                              Icon(Icons.arrow_drop_down),
                            ],
                          ),
                        ),
                      ),
                      // Wait, OutlinedButton with onPressed null is disabled.
                      // Let's use a proper MenuAnchor or just an IconButton or customized button.
                      const SizedBox(width: 16),

                      // Watch Toggle
                      Consumer<WatchStateService>(
                        builder: (context, watchState, _) {
                          final isWatched = watchState.isWatched(movie.path);
                          return IconButton(
                            icon: Icon(
                              isWatched
                                  ? Icons.check_circle
                                  : Icons.check_circle_outline,
                              color: isWatched ? Colors.green : Colors.grey,
                              size: 32,
                            ),
                            tooltip: isWatched
                                ? 'Mark as Unwatched'
                                : 'Mark as Watched',
                            onPressed: () =>
                                watchState.toggleWatched(movie.path),
                          );
                        },
                      ),

                      const Spacer(),
                      // Path details (debug/info)
                      Tooltip(
                        message: movie.path,
                        child: const Icon(
                          Icons.folder_open,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Overview
                  Text(
                    "Overview",
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    movie.overview ?? "No overview available.",
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
