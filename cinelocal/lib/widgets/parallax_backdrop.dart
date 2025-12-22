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

    return AnimatedBuilder(
      animation: scrollController,
      builder: (context, child) {
        double offset = 0;
        if (scrollController.hasClients) {
          offset = scrollController.offset;
        }
        // Parallax effect: moves slower than scroll
        // Negative translation because as we scroll DOWN (positive offset),
        // we want image to move UP but slower, creating depth.
        // Actually, if we are in a Stack, and the content scrolls UP over it,
        // we want the background to scroll UP but slower.
        // Standard parallax y = offset * ratio.

        return Transform.translate(
          offset: Offset(0, -offset * parallaxRatio),
          child: SizedBox(
            // Make it tall enough so it doesn't run out during scroll
            // We can just pin it to the top of the stack and let it clip?
            // Or give it a fixed large height.
            // Best approach for top banner:

            // Actually, simplest is just fixed height + alignment.
            // But let's try just translating the container.
            // If we translate UP, we need more pixels at the bottom?
            // No, usually backdrops are fixed at top.
            height: 800, // Fixed large height for backdrop area
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 1. Base Layer (Low Blur for cinematic feel)
                ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                  child: BackdropImage(
                    path: path,
                    tmdbId: tmdbId,
                    type: type,
                    fit: BoxFit.cover,
                    showOverlay: false, // We control overlay manually
                  ),
                ),

                // 2. High Blur Overlay (Masked)
                ShaderMask(
                  shaderCallback: (rect) {
                    return const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.35, 0.6, 1.0],
                      colors: [
                        Colors.transparent,
                        Colors
                            .black12, // Opacity ~0.15 (using black to represent alpha in mask)
                        Colors.black54, // Opacity ~0.6
                        Colors.black, // Opacity 1.0
                      ],
                    ).createShader(rect);
                  },
                  blendMode: BlendMode.dstIn,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: BackdropImage(
                      path: path,
                      tmdbId: tmdbId,
                      type: type,
                      fit: BoxFit.cover,
                      showOverlay: false,
                    ),
                  ),
                ),

                // 3. Vignette (Radial Gradient)
                Container(
                  decoration: const BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 1.0,
                      colors: [Colors.transparent, Colors.black54],
                      stops: [0.3, 1.0],
                    ),
                  ),
                ),

                // 4. Darkening Gradient Overlay (Custom stops)
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withOpacity(0.75),
                        Colors.black.withOpacity(0.40),
                        Colors.black.withOpacity(0.10),
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                ),

                // 5. Content Transition Gradient (Seamless fade to background)
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Theme.of(
                          context,
                        ).scaffoldBackgroundColor, // Solid at bottom
                        Theme.of(context).scaffoldBackgroundColor.withOpacity(
                          0.0,
                        ), // Transparent at top
                      ],
                      stops: const [0.0, 0.3], // Match scaffold background fade
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
