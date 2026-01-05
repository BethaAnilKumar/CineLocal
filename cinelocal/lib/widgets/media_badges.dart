import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/media_badge_service.dart';
import 'info_chip.dart';

class MediaBadges extends StatelessWidget {
  final String path;

  const MediaBadges({super.key, required this.path});

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty) return const SizedBox();

    return FutureBuilder<MediaBadgesData?>(
      future: context.read<MediaBadgeService>().getBadges(path),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data == null) {
          return const SizedBox();
        }

        final data = snapshot.data!;
        if (!data.hasData) return const SizedBox();

        final List<String> items = [];
        if (data.resolution != null) items.add(data.resolution!);
        if (data.dynamicRange != null) items.add(data.dynamicRange!);
        if (data.videoCodec != null) items.add(data.videoCodec!);

        // Add all audio badges
        items.addAll(data.audioBadges);

        // Add language chip
        if (data.languageChip != null) {
          items.add(data.languageChip!);
        }

        if (items.isEmpty) return const SizedBox();

        return _MediaBadgesWrapper(items: items);
      },
    );
  }
}

class _MediaBadgesWrapper extends StatefulWidget {
  final List<String> items;

  const _MediaBadgesWrapper({required this.items});

  @override
  State<_MediaBadgesWrapper> createState() => _MediaBadgesWrapperState();
}

class _MediaBadgesWrapperState extends State<_MediaBadgesWrapper>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: widget.items.map((label) {
          return InfoChip(label);
        }).toList(),
      ),
    );
  }
}
