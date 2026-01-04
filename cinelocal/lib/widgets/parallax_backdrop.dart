import 'package:flutter/material.dart';
import 'dart:ui';
import '../widgets/backdrop_image.dart';

class ParallaxBackdrop extends StatelessWidget {
  final ScrollController scrollController;
  final String? path;
  final int? tmdbId;
  final String type; // 'movie' or 'tv'
  final double parallaxRatio;

  const ParallaxBackdrop({
    super.key,
    required this.scrollController,
    required this.path,
    required this.tmdbId,
    required this.type,
    this.parallaxRatio = 0.15,
  });

  @override
  Widget build(BuildContext context) {
    if (path == null) return const SizedBox();

    // Respect Reduce Motion preference
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      return _buildStaticBackdrop(context);
    }
    return AnimatedBuilder(
      animation: scrollController,
      child: _buildStaticBackdrop(context),
      builder: (context, child) {
        double offset = 0;
        if (scrollController.hasClients) {
          offset = scrollController.offset;
        }

        // Advanced Parallax Logic
        // 1. Clamp input range (0 to 600px scroll)
        const double maxScrollInput = 600.0;
        final double progress = (offset / maxScrollInput).clamp(0.0, 1.0);

        // 2. Apply Easing (easeOutCubic)
        // This makes the backdrop settle smoothly even if scroll is linear
        final double easedProgress = Curves.easeOutCubic.transform(progress);

        // 3. Map to Output Range (0 to -120px)
        // Max translation of 120px implies a subtly moving background
        const double maxTranslation = 120.0;
        final double yTranslation = -maxTranslation * easedProgress;

        return Transform.translate(
          offset: Offset(0, yTranslation),
          child: child,
        );
      },
    );
  }

  Widget _buildStaticBackdrop(BuildContext context) {
    final scaffoldColor = Theme.of(context).scaffoldBackgroundColor;

    return SizedBox(
      height: 800, // Fixed large height for backdrop area
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Clean Base Image (No Blur)
          BackdropImage(
            path: path,
            tmdbId: tmdbId,
            type: type,
            fit: BoxFit.cover,
            showOverlay: false,
          ),

          // 2. Top Gradient (Shadow for AppBar/Status Bar)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black45, Colors.transparent],
                stops: [0.0, 0.25],
              ),
            ),
          ),

          // 3. Bottom Gradient (Seamless transition to content)
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  scaffoldColor,
                  scaffoldColor.withOpacity(0.9),
                  scaffoldColor.withOpacity(0.4),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.15, 0.4, 0.75],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
