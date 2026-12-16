import 'package:flutter/material.dart';

import '../tokens.dart';

/// Loading skeleton block. Static when reduced motion is requested.
///
/// Placeholders reserve the same space/layout as the real content so the
/// screen doesn't jump when data arrives (avoids layout-shift jank).
class McfSkeleton extends StatelessWidget {
  const McfSkeleton({super.key, this.width, this.height = 16, this.radius = AppRadii.md});

  /// Block width. Null = fill available width.
  final double? width;

  /// Block height in dp (defaults to a text-line-ish 16).
  final double height;

  /// Corner radius from the radii scale.
  final double radius;

  @override
  Widget build(BuildContext context) {
    // Token surface for the block fill.
    final c = AppColors.of(context);

    // Reduced motion: render a plain static block — no pulsing.
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(radius)),
      );
    }

    // Otherwise: a gentle opacity pulse (0.55 → 0.9, 700ms, easeInOut)
    // to signal "loading" without a distracting spinner.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.55, end: 0.9),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOut,
      builder: (context, opacity, child) => Opacity(opacity: opacity, child: child),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(radius)),
      ),
    );
  }
}

/// Card-shaped skeleton used by the gallery + dashboard loading state.
/// Mirrors the dashboard layout: caption, big amount, card, two rows —
/// so the real screen replaces it 1:1 when data arrives.
class McfSkeletonCard extends StatelessWidget {
  const McfSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    // One semantics label ("Loading") for the whole placeholder group.
    // NOTE: intentionally NOT const — a const here fails because the
    // skeleton pulse children rebuild (caught by the analyzer earlier).
    return Semantics(
      label: 'Loading',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          McfSkeleton(height: 20, width: 140),
          SizedBox(height: 12),
          McfSkeleton(height: 36, width: 200),
          SizedBox(height: 16),
          McfSkeleton(height: 120),
          SizedBox(height: 12),
          McfSkeleton(height: 64),
          SizedBox(height: 12),
          McfSkeleton(height: 64),
        ],
      ),
    );
  }
}