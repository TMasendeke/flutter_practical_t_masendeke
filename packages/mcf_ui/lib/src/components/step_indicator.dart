import 'package:flutter/material.dart';

import '../tokens.dart';

/// Horizontal step indicator with labels, progress semantics, and a
/// reduced-motion-friendly (static) rendering.
///
/// Used at the top of the wallet and identity flows so users always
/// know where they are ("Step 2 of 4: Terms").
class McfStepIndicator extends StatelessWidget {
  const McfStepIndicator({
    super.key,
    required this.labels,
    required this.currentIndex,
  });

  /// Step names in order, e.g. ["Summary", "Terms", "Verify code", "Done"].
  final List<String> labels;

  /// 0-based index of the current step.
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    // Tokens + text styles.
    final c = AppColors.of(context);
    final tt = Theme.of(context).textTheme;

    // Reduced motion (system setting): no pulse animation on current dot.
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    // Progress fraction for the bar at the bottom: step N of M done.
    // Clamped so an out-of-range index can never break the bar.
    final progress = labels.isEmpty
        ? 0.0
        : ((currentIndex + 1) / labels.length).clamp(0.0, 1.0);

    // One semantics node announces position + current step name.
    return Semantics(
      label:
          'Step ${currentIndex + 1} of ${labels.length}: ${currentIndex < labels.length ? labels[currentIndex] : ''}',
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Dot row: [dot]—[line]—[dot]—[line]—[dot]…
          Row(
            children: [
              for (int i = 0; i < labels.length; i++) ...[
                _StepDot(
                  index: i,
                  isCurrent: i == currentIndex,
                  isDone: i < currentIndex,
                  reduceMotion: reduceMotion,
                  colors: c,
                ),
                // Connector line (none after the last dot). Done connectors
                // use primary; upcoming ones use the outline token.
                if (i < labels.length - 1)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      color: i < currentIndex ? c.primary : c.outline,
                    ),
                  ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // Labels wrap below dots on narrow screens — never truncate step names away.
          // A Wrap (not a Row) so long names flow onto a second line at
          // 360px / 200% text instead of overflowing.
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: 2,
            children: [
              for (int i = 0; i < labels.length; i++)
                Text(
                  '${i + 1}. ${labels[i]}',
                  style: tt.labelSmall?.copyWith(
                    color: i == currentIndex ? c.primary : c.muted,
                    fontWeight:
                        i == currentIndex ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // Thin progress bar mirroring the fraction computed above.
          ClipRRect(
            borderRadius: AppRadii.pillShape,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: c.surfaceAlt,
              color: c.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Private: one numbered/check circle in the step indicator.
class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.index,
    required this.isCurrent,
    required this.isDone,
    required this.reduceMotion,
    required this.colors,
  });

  /// 0-based position (displayed as position+1, or a check when done).
  final int index;
  final bool isCurrent;
  final bool isDone;
  final bool reduceMotion;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    // Done/current dots are filled primary with on-primary content;
    // upcoming dots are surfaceAlt with muted numbers.
    final bg = isDone || isCurrent ? colors.primary : colors.surfaceAlt;
    final fg = isDone || isCurrent ? colors.onPrimary : colors.muted;

    // The dot itself: check icon when done, number otherwise.
    final dot = Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: isDone
          ? Icon(Icons.check_outlined, size: 18, color: fg)
          : Text('${index + 1}',
              style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 13)),
    );

    // Reduced motion OR not the current step → static dot, nothing to animate.
    if (reduceMotion || !isCurrent) return dot;

    // Gentle one-shot scale-in pulse for the current step.
    // (Motion-tokens duration/curve; skipped entirely above when the
    // user has reduced-motion enabled at OS level.)
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.92, end: 1.0),
      duration: AppMotion.normal,
      curve: AppMotion.emphasized,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: dot,
    );
  }
}