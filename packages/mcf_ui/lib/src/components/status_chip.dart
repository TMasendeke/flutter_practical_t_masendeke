import 'package:flutter/material.dart';

import '../tokens.dart';

/// Colour meaning of a [McfStatusChip]. Colour is never the only signal:
/// every tone also has a distinct icon and a text label.
enum McfChipTone { success, warning, error, info, neutral }

/// Status chip with icon + label. Colour is never the only signal.
class McfStatusChip extends StatelessWidget {
  const McfStatusChip({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  /// Short status text, e.g. "Identity verified", "Not in wallet".
  final String label;

  /// Determines the container/foreground token pair (see build()).
  final McfChipTone tone;

  /// Optional icon override. Null = the tone's default outlined icon.
  final IconData? icon;

  /// Each tone has a recognisable outlined icon, so meaning survives
  /// colour-blindness and greyscale printing/screenshots.
  IconData get _defaultIcon => switch (tone) {
        McfChipTone.success => Icons.check_circle_outline,
        McfChipTone.warning => Icons.warning_amber_outlined,
        McfChipTone.error => Icons.error_outline,
        McfChipTone.info => Icons.info_outline,
        McfChipTone.neutral => Icons.circle_outlined,
      };

  @override
  Widget build(BuildContext context) {
    // Tokens first — every colour below comes from the semantic set.
    final c = AppColors.of(context);

    // Map each tone to its (container, on-container) token pair.
    // These pairs are the ones verified at WCAG AA in both themes.
    final (Color bg, Color fg) = switch (tone) {
      McfChipTone.success => (c.successContainer, c.onSuccessContainer),
      McfChipTone.warning => (c.warningContainer, c.onWarningContainer),
      McfChipTone.error => (c.errorContainer, c.onErrorContainer),
      McfChipTone.info => (c.infoContainer, c.onInfoContainer),
      McfChipTone.neutral => (c.surfaceAlt, c.onSurface),
    };

    // Semantics label = the visible label, announced once. The inner
    // Icon/Text are not excluded because they carry no extra semantics
    // (Icon is decorative by default), so this stays simple and correct.
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(color: bg, borderRadius: AppRadii.pillShape),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Icon uses the tone's "on-container" colour for contrast.
        Icon(icon ?? _defaultIcon, size: 16, color: fg),
        const SizedBox(width: 6),
        // Flexible so a long label ellipsises instead of overflowing
        // its parent on narrow (360px) screens or at 200% text size.
                Flexible(                       // ← replace from here to EOF
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg, fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),                            // closes Text
        ),                              // closes Flexible
      ],                                // closes children list
    ),                                  // closes Row
  ),                                    // closes Container
);                                      // closes Semantics (the return)
  }                                     // closes build()
}                                       // closes class