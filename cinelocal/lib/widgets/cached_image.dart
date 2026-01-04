import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/cache_service.dart';

class CachedImage extends StatelessWidget {
  final String? path;
  final String size;
  final BoxFit fit;
  final Alignment alignment;

  const CachedImage({
    super.key,
    required this.path,
    this.size = 'w342',
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    if (path == null) {
      return Container(
        color: Colors.grey[900],
        child: const Icon(Icons.movie, size: 48, color: Colors.white24),
      );
    }

    return FutureBuilder<File?>(
      future: context.read<CacheService>().getImageFile(path!, size: size),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.data != null) {
          return Image.file(
            snapshot.data!,
            fit: fit,
            alignment: alignment,
            errorBuilder: (_, __, ___) => Container(
              color: Colors.grey[900],
              child: const Icon(Icons.broken_image),
            ),
          );
        }
        return Container(
          color: Colors.grey[900],
          child: const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      },
    );
  }
}
