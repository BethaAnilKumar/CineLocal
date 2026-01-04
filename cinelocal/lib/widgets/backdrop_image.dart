import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/cache_service.dart';

class BackdropImage extends StatefulWidget {
  final String? path;
  final int? tmdbId;
  final String type; // 'movie' or 'tv'
  final BoxFit fit;
  final bool showOverlay;

  const BackdropImage({
    super.key,
    required this.path,
    required this.tmdbId,
    required this.type,
    this.fit = BoxFit.cover,
    this.showOverlay = true,
  });

  @override
  State<BackdropImage> createState() => _BackdropImageState();
}

class _BackdropImageState extends State<BackdropImage> {
  Future<File?>? _backdropFuture;

  @override
  void initState() {
    super.initState();
    _loadBackdrop();
  }

  @override
  void didUpdateWidget(BackdropImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.path != oldWidget.path || widget.tmdbId != oldWidget.tmdbId) {
      _loadBackdrop();
    }
  }

  void _loadBackdrop() {
    if (widget.path == null || widget.tmdbId == null) {
      _backdropFuture = null;
      return;
    }
    _backdropFuture = context.read<CacheService>().getBackdropFile(
      widget.path!,
      widget.type,
      widget.tmdbId!,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.path == null || widget.tmdbId == null) {
      return _buildPlaceholder(context);
    }

    return FutureBuilder<File?>(
      future: _backdropFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.data != null) {
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.file(
                snapshot.data!,
                fit: widget.fit,
                errorBuilder: (_, __, ___) => _buildPlaceholder(context),
              ),
              if (widget.showOverlay)
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).scaffoldBackgroundColor,
                        Colors.transparent,
                      ],
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      stops: const [0.0, 0.6],
                    ),
                  ),
                ),
            ],
          );
        }

        // While loading or if failed unique backdrop, show placeholder
        // Check if we want a loading spinner or just the dark background
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(color: const Color(0xFF101010));
        }

        return _buildPlaceholder(context);
      },
    );
  }

  Widget _buildPlaceholder(BuildContext context) {
    return Container(
      color: const Color(0xFF151515),
      child: Center(
        child: Icon(
          Icons.movie_creation_outlined,
          size: 64,
          color: Colors.white.withOpacity(0.05),
        ),
      ),
    );
  }
}
