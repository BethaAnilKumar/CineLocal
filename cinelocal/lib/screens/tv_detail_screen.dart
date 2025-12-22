import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/tv_show.dart';
import '../models/episode.dart';
import '../widgets/cached_image.dart';
import '../services/playback_service.dart';
import '../services/watch_state_service.dart';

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

  @override
  void initState() {
    super.initState();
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
  Widget build(BuildContext context) {
    final episodes = _seasons[_selectedSeason] ?? [];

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
            // Header (Same as Movie)
            Stack(
              alignment: Alignment.bottomLeft,
              children: [
                SizedBox(
                  height: 300,
                  width: double.infinity,
                  child: CachedImage(
                    path: widget.show.backdropPath ?? widget.show.posterPath,
                    size: 'w500',
                    fit: BoxFit.cover,
                  ),
                ),
                Container(
                  height: 300,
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
                        width: 100,
                        height: 150,
                        child: Card(
                          elevation: 8,
                          child: CachedImage(path: widget.show.posterPath),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              widget.show.title,
                              style: Theme.of(context).textTheme.headlineMedium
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
                            if (widget.show.year != null)
                              Text(
                                '${widget.show.year}',
                                style: const TextStyle(color: Colors.white70),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Season Selector
            SizedBox(
              height: 50,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                scrollDirection: Axis.horizontal,
                itemCount: _seasonNumbers.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final s = _seasonNumbers[index];
                  final isSelected = s == _selectedSeason;
                  return ChoiceChip(
                    label: Text('Season $s'),
                    selected: isSelected,
                    onSelected: (val) {
                      if (val) setState(() => _selectedSeason = s);
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // Episode List
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: episodes.length,
              itemBuilder: (context, index) {
                final ep = episodes[index];
                return Consumer<WatchStateService>(
                  builder: (context, watchState, _) {
                    final isWatched = watchState.isWatched(ep.path);
                    return Card(
                      color: isWatched ? Colors.white10 : null,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () =>
                            context.read<PlaybackService>().playVideo(ep.path),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 100,
                                height: 56,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: CachedImage(
                                    path: ep.stillPath,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${ep.episodeNumber}. ${ep.title}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (ep.overview != null)
                                      Text(
                                        ep.overview!,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                  ],
                                ),
                              ),

                              IconButton(
                                icon: const Icon(Icons.play_arrow),
                                onPressed: () => context
                                    .read<PlaybackService>()
                                    .playVideo(ep.path),
                              ),

                              IconButton(
                                icon: Icon(
                                  isWatched
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  color: isWatched ? Colors.green : Colors.grey,
                                ),
                                onPressed: () =>
                                    watchState.toggleWatched(ep.path),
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
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}
