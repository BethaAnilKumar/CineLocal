import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../services/tmdb_service.dart';
import 'cached_image.dart';

class ManualSearchDialog extends StatefulWidget {
  final String initialQuery;
  final MediaType type;

  const ManualSearchDialog({
    super.key,
    required this.initialQuery,
    required this.type,
  });

  @override
  State<ManualSearchDialog> createState() => _ManualSearchDialogState();
}

class _ManualSearchDialogState extends State<ManualSearchDialog> {
  late TextEditingController _controller;
  List<Map<String, dynamic>> _results = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    _search();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_controller.text.isEmpty) return;

    setState(() => _isLoading = true);
    _results = []; // Clear previous results

    try {
      final tmdb = context.read<TmdbService>();
      List<Map<String, dynamic>> results;

      if (widget.type == MediaType.movie) {
        results = await tmdb.searchMovies(_controller.text);
      } else {
        results = await tmdb.searchShows(_controller.text);
      }

      if (mounted) {
        setState(() {
          _results = results;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Search failed: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 600,
        height: 600,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Fix Match', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      labelText: 'Search Query',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _search,
                  icon: const Icon(Icons.search),
                  label: const Text('Search'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _results.isEmpty
                  ? const Center(child: Text('No results found'))
                  : ListView.separated(
                      itemCount: _results.length,
                      separatorBuilder: (_, __) => const Divider(),
                      itemBuilder: (context, index) {
                        final item = _results[index];
                        final posterPath = item['poster_path'];
                        final title =
                            item['title'] ?? item['name'] ?? 'Unknown';
                        final date =
                            item['release_date'] ?? item['first_air_date'];
                        final year = date != null && date.length >= 4
                            ? date.substring(0, 4)
                            : '';

                        return ListTile(
                          leading: SizedBox(
                            width: 50,
                            height: 75,
                            child: posterPath != null
                                ? CachedImage(
                                    path: posterPath,
                                    fit: BoxFit.cover,
                                  )
                                : Container(color: Colors.grey),
                          ),
                          title: Text('$title ($year)'),
                          subtitle: Text(
                            item['overview'] ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),
                          onTap: () {
                            Navigator.of(context).pop(item);
                          },
                        );
                      },
                    ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
