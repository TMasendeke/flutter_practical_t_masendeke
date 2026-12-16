import 'package:flutter/material.dart';

import '../tokens.dart';

/// Standard tappable list row with leading/trailing slots and 48dp target.
///
/// Used for: activity transactions on the dashboard, and the settings /
/// debug rows. The row builds its own bottom divider from tokens so
/// lists look consistent without a ListTile theme override.
class McfListRow extends StatelessWidget {
  const McfListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.semanticLabel,
  });

  /// Main line of text (merchant name, setting name, …). Wraps to 2 lines.
  final String title;

  /// Smaller grey line under [title] (date/note, description). Optional.
  final String? subtitle;

  /// Widget at the far left (usually a 44dp circular icon container).
  final Widget? leading;

  /// Widget at the far right (amount text, switch, …). Optional.
  /// When null AND [onTap] is set, a chevron is shown instead.
  final Widget? trailing;

  /// Tap handler. Null = the row is display-only (still readable).
  final VoidCallback? onTap;

  /// Optional screen-reader override. Default reads "title, subtitle",
  /// which is wrong for amounts — callers pass e.g.
  /// "Shoprite Harare, -$42.50, Card purchase" for transactions.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    // Tokens + text styles — no raw colours in this widget.
    final c = AppColors.of(context);
    final tt = Theme.of(context).textTheme;

    // One combined label so screen readers read the row as a unit.
    final semantic = semanticLabel ??
        '$title${subtitle != null ? ', $subtitle' : ''}';

    return Semantics(
      button: onTap != null,
      label: semantic,
      child: InkWell(
        onTap: onTap,
        child: Container(
          // At least 56dp tall: comfortably above the 48dp minimum target.
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            // Hairline divider under each row (decorative: 30% opacity).
            border: Border(
              bottom: BorderSide(color: c.outline.withValues(alpha: 0.3)),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Optional leading slot + fixed gap.
              if (leading != null) ...[
                leading!,
                const SizedBox(width: AppSpacing.md),
              ],
              // Title/subtitle column takes all remaining space and
              // ellipsises/wraps instead of overflowing.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: tt.bodyLarge
                          ?.copyWith(color: c.onSurface, fontWeight: FontWeight.w500),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: tt.bodySmall?.copyWith(color: c.muted),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              // Right side: caller's trailing widget wins; otherwise a
              // chevron signals "this row opens something" when tappable.
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.sm),
                trailing!,
              ] else if (onTap != null)
                Icon(Icons.chevron_right_outlined, color: c.muted, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}