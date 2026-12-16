import 'package:flutter/material.dart';

import '../tokens.dart';

/// One selectable option in a [McfSegmentedControl].
/// [T] is your value type (e.g. `ThemeMode`, `String`, an enum), so the
/// control never needs to know what it is selecting between.
class McfSegmentOption<T> {
  const McfSegmentOption({required this.value, required this.label, this.icon});

  /// The value returned when this option is tapped / currently selected.
  final T value;

  /// Visible text. Ellipsised inside the segment on narrow screens.
  final String label;

  /// Optional leading outlined icon (theme picker uses sun/moon/auto icons).
  final IconData? icon;
}

/// Segmented control with 48dp segments. Wraps gracefully on narrow widths
/// (options shrink; labels ellipsise rather than overflowing).
///
/// Accessibility: each segment is a button with a `selected` state, so
/// screen readers announce e.g. "Dark, selected, button".
class McfSegmentedControl<T> extends StatelessWidget {
  const McfSegmentedControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.semanticLabel,
  });

  /// All choices, rendered left-to-right with equal width (Expanded).
  final List<McfSegmentOption<T>> options;

  /// Currently selected value — must equal one option's `value`.
  final T selected;

  /// Called with the tapped option's value. Null disables the whole control.
  final ValueChanged<T>? onChanged;

  /// Optional group label for screen readers, e.g. "Theme".
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    // Tokens: pill background uses surfaceAlt, selected segment uses
    // primaryContainer — a pair verified for contrast in both themes.
    final c = AppColors.of(context);

    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: AppRadii.pillShape,
          border: Border.all(color: c.outline.withValues(alpha: 0.5)),
        ),
        // One Expanded segment per option = equal widths at any screen
        // width. On 360px phones each segment is ~104dp — labels ellipsise.
        child: Row(
          children: [
            for (final opt in options)
              Expanded(
                child: _Segment<T>(
                  option: opt,
                  isSelected: opt.value == selected,
                  onTap: onChanged == null ? null : () => onChanged!(opt.value),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Private: a single segment pill. Kept separate so the control widget
/// stays readable and the segment can manage its own selected styling.
class _Segment<T> extends StatelessWidget {
  const _Segment({required this.option, required this.isSelected, this.onTap});

  final McfSegmentOption<T> option;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Tokens + text style from the theme.
    final c = AppColors.of(context);
    final tt = Theme.of(context).textTheme;

    // Selected = emphasised (primary container colours + bold text).
    // Unselected = muted text on transparent, so selection is never
    // communicated by colour alone (weight + container both change).
    final fg = isSelected ? c.onPrimaryContainer : c.muted;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: onTap != null,
      label: option.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.pillShape,
        child: Container(
          // 48dp minimum height = accessible touch target.
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? c.primaryContainer : Colors.transparent,
            borderRadius: AppRadii.pillShape,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (option.icon != null) ...[
                Icon(option.icon, size: 18, color: fg),
                const SizedBox(width: 4),
              ],
              // Flexible+ellipsis: long labels shrink gracefully instead
              // of overflowing the segment (360px / 200% text safety).
              Flexible(
                child: Text(
                  option.label,
                  style: tt.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}