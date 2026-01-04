import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/tv_show.dart';
import '../models/episode.dart';
import '../widgets/cached_image.dart';
import '../widgets/parallax_backdrop.dart';
import '../widgets/cast_list.dart';
import '../services/playback_service.dart';
import '../services/watch_state_service.dart';
import '../services/library_service.dart';
import '../services/tmdb_service.dart';
import '../widgets/manual_search_dialog.dart';
import '../models/media_item.dart'; // MediaType

class TVDetailScreen extends StatefulWidget {
  final TVShow show;

  const TVDetailScreen({super.key, required this.show});

  @override
  State<TVDetailScreen> createState() => _TVDetailScreenState();
}

class _TVDetailScreenState extends State<TVDetailScreen> {
  late Map<int, List<Episode>> _seasons;
  late List<int> _seasonNumbers;
  int _selectedSeason = 1;

  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _seasons = {};
    for (var ep in widget.show.episodes) {
      if (!_seasons.containsKey(ep.seasonNumber)) {
        _seasons[ep.seasonNumber] = [];
      }
      _seasons[ep.seasonNumber]!.add(ep);
    }
    _seasonNumbers = _seasons.keys.toList()..sort();
    if (_seasonNumbers.isNotEmpty) {
      _selectedSeason = _seasonNumbers.first;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final episodes = _seasons[_selectedSeason] ?? [];
    final size = MediaQuery.of(context).size;
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): () {
          if (episodes.isNotEmpty) {
            context.read<PlaybackService>().playVideo(episodes.first.path);
          }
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
            actions: [
              PopupMenuButton<String>(
                icon: const CircleAvatar(
                  backgroundColor: Colors.black45,
                  child: Icon(Icons.more_vert, color: Colors.white),
                ),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'fix_match',
                    child: Text('Fix Match...'),
                  ),
                ],
                onSelected: (value) async {
                  if (value == 'fix_match') {
                    _openFixMatchDialog();
                  }
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Stack(
            children: [
              // Parallax Backdrop
              ParallaxBackdrop(
                scrollController: _scrollController,
                path: widget.show.backdropPath ?? widget.show.posterPath,
                tmdbId: widget.show.tmdbId,
                type: 'tv',
              ),

              SingleChildScrollView(
                controller: _scrollController,
                child: Column(
                  children: [
                    // Dynamic Spacer
                    SizedBox(height: size.height * 0.45),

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
                            // 1. Header Content (Poster + Title)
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
                                      path: widget.show.posterPath,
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
                                      if (widget.show.logoPath != null)
                                        Container(
                                          constraints: const BoxConstraints(
                                            maxHeight: 100,
                                            maxWidth: 280,
                                          ),
                                          margin: const EdgeInsets.only(
                                            bottom: 12,
                                          ),
                                          child: CachedImage(
                                            path: widget.show.logoPath,
                                            fit: BoxFit.contain,
                                            alignment: Alignment.centerLeft,
                                          ),
                                        )
                                      else
                                        Text(
                                          widget.show.title,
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
                                          if (widget.show.year != null)
                                            _buildInfoChip(
                                              context,
                                              '${widget.show.year}',
                                            ),
                                          if (widget.show.year != null &&
                                              widget.show.rating != null)
                                            const SizedBox(width: 8),
                                          if (widget.show.rating != null)
                                            _buildInfoChip(
                                              context,
                                              widget.show.rating!
                                                  .toStringAsFixed(1),
                                              icon: Icons.star_rounded,
                                              iconColor: Colors.amber,
                                            ),
                                          const SizedBox(width: 8),
                                          _buildInfoChip(
                                            context,
                                            '${_seasons.length} Seasons',
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 32),

                            // 2. Overview
                            if (widget.show.overview != null &&
                                widget.show.overview!.isNotEmpty) ...[
                              Text(
                                widget.show.overview!,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodyLarge?.copyWith(
                                  height: 1.6,
                                  color: Colors.grey[300],
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 32),
                            ],

                            // 3. Season Selector
                            SizedBox(
                              height: 48,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _seasonNumbers.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (context, index) {
                                  final s = _seasonNumbers[index];
                                  final isSelected = s == _selectedSeason;
                                  return FilterChip(
                                    label: Text('Season $s'),
                                    selected: isSelected,
                                    onSelected: (val) {
                                      if (val)
                                        setState(() => _selectedSeason = s);
                                    },
                                    showCheckmark: false,
                                    labelStyle: TextStyle(
                                      color: isSelected
                                          ? Colors.black
                                          : Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    backgroundColor: Colors.white10,
                                    selectedColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                      side: BorderSide.none,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 4,
                                    ),
                                  );
                                },
                              ),
                            ),

                            const SizedBox(height: 24),

                            // 4. Episode List
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              padding: EdgeInsets.zero,
                              itemCount: episodes.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 16),
                              itemBuilder: (context, index) {
                                final ep = episodes[index];
                                return Consumer<WatchStateService>(
                                  builder: (context, watchState, _) {
                                    final isWatched = watchState.isWatched(
                                      ep.path,
                                    );
                                    return _buildEpisodeCard(
                                      ep,
                                      isWatched,
                                      watchState,
                                    );
                                  },
                                );
                              },
                            ),

                            const SizedBox(height: 32),

                            // 5. Cast
                            if (widget.show.cast.isNotEmpty) ...[
                              Text(
                                "Top Cast",
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 16),
                              CastList(cast: widget.show.cast),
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

  Widget _buildEpisodeCard(
    Episode ep,
    bool isWatched,
    WatchStateService watchState,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: isWatched ? Colors.white.withOpacity(0.05) : Colors.white10,
        border: Border.all(color: Colors.white10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.read<PlaybackService>().playVideo(ep.path),
          child: Row(
            children: [
              // Thumbnail
              SizedBox(
                width: 140,
                height: 80,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedImage(path: ep.stillPath, fit: BoxFit.cover),
                    Container(color: Colors.black26),
                    Center(
                      child: Icon(
                        Icons.play_circle_outline,
                        color: Colors.white70,
                        size: 32,
                      ),
                    ),
                  ],
                ),
              ),

              // Details
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${ep.episodeNumber}. ${ep.title}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      if (ep.overview != null && ep.overview!.isNotEmpty)
                        Text(
                          ep.overview!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white60, fontSize: 13),
                        ),
                    ],
                  ),
                ),
              ),

              // Actions
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white54),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'toggle_watch',
                    child: Text(
                      isWatched ? 'Mark as Unwatched' : 'Mark as Watched',
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'open_with',
                    child: Text('Open with...'),
                  ),
                  const PopupMenuItem(
                    value: 'select_player',
                    child: Text('Select Player...'),
                  ),
                ],
                onSelected: (value) {
                  if (value == 'toggle_watch') {
                    watchState.toggleWatched(ep.path);
                  } else if (value == 'open_with') {
                    context.read<PlaybackService>().openWith(ep.path);
                  } else if (value == 'select_player') {
                    context.read<PlaybackService>().pickPlayer(ep.path);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openFixMatchDialog() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => ManualSearchDialog(
        initialQuery: widget.show.title,
        type: MediaType.tv,
      ),
    );

    if (result != null && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Updating metadata...')));

      try {
        final dummyWithEps = TVShow(
          path: widget.show.path,
          title: '',
          tmdbId: result['id'],
          episodes: widget.show.episodes,
        );

        final fullData = await context.read<TmdbService>().getShowMetadata(
          dummyWithEps,
        );

        if (fullData != null && mounted) {
          await context.read<LibraryService>().updateShowMetadata(
            widget.show,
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
