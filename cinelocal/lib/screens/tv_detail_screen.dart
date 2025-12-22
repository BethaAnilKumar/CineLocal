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

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): () {
          // Play first episode of selected season? Or play next unwatched?
          // "Play" button usually plays first item or continues.
          // For now, let's just pick the first episode of the selected season to be safe/simple
          if (episodes.isNotEmpty) {
            context.read<PlaybackService>().playVideo(episodes.first.path);
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: const BackButton(),
            actions: [
              PopupMenuButton<String>(
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'fix_match',
                    child: Text('Fix Match...'),
                  ),
                ],
                onSelected: (value) async {
                  if (value == 'fix_match') {
                    final result = await showDialog<Map<String, dynamic>>(
                      context: context,
                      builder: (_) => ManualSearchDialog(
                        initialQuery: widget.show.title,
                        type: MediaType.tv,
                      ),
                    );

                    if (result != null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Updating metadata...')),
                      );

                      try {
                        final dummyWithEps = TVShow(
                          path: widget.show.path,
                          title: '',
                          tmdbId: result['id'],
                          episodes: widget.show.episodes,
                        );

                        final fullData = await context
                            .read<TmdbService>()
                            .getShowMetadata(dummyWithEps);

                        if (fullData != null && context.mounted) {
                          await context
                              .read<LibraryService>()
                              .updateShowMetadata(widget.show, fullData);

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Metadata updated!')),
                          );
                          if (context.mounted) Navigator.pop(context);
                        }
                      } catch (e) {
                        debugPrint("Update error: $e");
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Update failed: $e')),
                          );
                        }
                      }
                    }
                  }
                },
              ),
            ],
          ),

          body: Stack(
            children: [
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
                    const SizedBox(height: 300),
                    Container(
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 0.0,
                        ), // Use 0 here but padding in children?
                        child: Column(
                          children: [
                            // Header Content
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24.0,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  SizedBox(
                                    width: 140,
                                    height: 210,
                                    child: Card(
                                      elevation: 12,
                                      shadowColor: Colors.black54,
                                      child: CachedImage(
                                        path: widget.show.posterPath,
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
                                          widget.show.title,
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
                                        if (widget.show.year != null)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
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
                                              '${widget.show.year}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 32),

                            // Season Selector
                            SizedBox(
                              height: 50,
                              child: ListView.separated(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                scrollDirection: Axis.horizontal,
                                itemCount: _seasonNumbers.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (context, index) {
                                  final s = _seasonNumbers[index];
                                  final isSelected = s == _selectedSeason;
                                  return ChoiceChip(
                                    label: Text('Season $s'),
                                    selected: isSelected,
                                    onSelected: (val) {
                                      if (val)
                                        setState(() => _selectedSeason = s);
                                    },
                                    // Make chips pop a bit
                                    selectedColor: Theme.of(
                                      context,
                                    ).colorScheme.primary.withOpacity(0.2),
                                    side: BorderSide(
                                      color: isSelected
                                          ? Theme.of(
                                              context,
                                            ).colorScheme.primary
                                          : Colors.white24,
                                    ),
                                  );
                                },
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Episode List
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                              ),
                              child: ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                padding: EdgeInsets.zero,
                                itemCount: episodes.length,
                                itemBuilder: (context, index) {
                                  final ep = episodes[index];
                                  return Consumer<WatchStateService>(
                                    builder: (context, watchState, _) {
                                      final isWatched = watchState.isWatched(
                                        ep.path,
                                      );
                                      return Card(
                                        color: isWatched
                                            ? Colors.white.withOpacity(0.05)
                                            : null,
                                        elevation: isWatched ? 0 : 2,
                                        margin: const EdgeInsets.only(
                                          bottom: 12,
                                        ),
                                        child: InkWell(
                                          onTap: () => context
                                              .read<PlaybackService>()
                                              .playVideo(ep.path),
                                          child: Padding(
                                            padding: const EdgeInsets.all(8.0),
                                            child: Row(
                                              children: [
                                                SizedBox(
                                                  width: 120,
                                                  height: 68,
                                                  child: ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                    child: CachedImage(
                                                      path: ep.stillPath,
                                                      fit: BoxFit.cover,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 16),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        '${ep.episodeNumber}. ${ep.title}',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 16,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                      if (ep.overview != null)
                                                        Text(
                                                          ep.overview!,
                                                          maxLines: 2,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: Theme.of(context)
                                                              .textTheme
                                                              .bodySmall
                                                              ?.copyWith(
                                                                color: Colors
                                                                    .white60,
                                                              ),
                                                        ),
                                                    ],
                                                  ),
                                                ),

                                                IconButton(
                                                  icon: const Icon(
                                                    Icons.play_arrow,
                                                  ),
                                                  onPressed: () => context
                                                      .read<PlaybackService>()
                                                      .playVideo(ep.path),
                                                ),
                                                PopupMenuButton<String>(
                                                  icon: const Icon(
                                                    Icons.more_vert,
                                                  ),
                                                  itemBuilder: (context) => [
                                                    const PopupMenuItem(
                                                      value: 'open_with',
                                                      child: Text(
                                                        'Open with...',
                                                      ),
                                                    ),
                                                    const PopupMenuItem(
                                                      value: 'select_player',
                                                      child: Text(
                                                        'Select Player...',
                                                      ),
                                                    ),
                                                  ],
                                                  onSelected: (value) {
                                                    if (value == 'open_with') {
                                                      context
                                                          .read<
                                                            PlaybackService
                                                          >()
                                                          .openWith(ep.path);
                                                    } else if (value ==
                                                        'select_player') {
                                                      context
                                                          .read<
                                                            PlaybackService
                                                          >()
                                                          .pickPlayer(ep.path);
                                                    }
                                                  },
                                                ),

                                                IconButton(
                                                  icon: Icon(
                                                    isWatched
                                                        ? Icons.check
                                                        : Icons.circle_outlined,
                                                    color: isWatched
                                                        ? Colors.green
                                                        : Colors.grey,
                                                  ),
                                                  onPressed: () => watchState
                                                      .toggleWatched(ep.path),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 32),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24.0,
                              ),
                              child: CastList(cast: widget.show.cast),
                            ),
                            const SizedBox(height: 64),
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
