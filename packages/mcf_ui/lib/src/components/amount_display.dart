import 'package:flutter/material.dart';

import '../tokens.dart';

/// Amount/balance display with a hide-balance affordance.
/// When hidden, screen readers announce "Balance hidden" instead of the value.
///
/// Privacy note: the real amount is still passed in by the caller, but it is
/// never *drawn* while hidden — only "••••••" is rendered — and the semantics
/// label switches to "… hidden" so the value can't be read aloud either.
class McfAmountDisplay extends StatelessWidget {
  const McfAmountDisplay({
    super.key,
    required this.amount,
    required this.currencySymbol,
    this.hidden = false,
    this.onToggleHidden,
    this.label = 'Available balance',
    this.alignment = CrossAxisAlignment.start,
  });

  /// Raw amount (e.g. 2486.35). Formatting is intentionally not done here
  /// beyond grouping — see app-level formatters for currency rules.
  final double amount;

  /// Shown before the number, e.g. `$`. Kept separate from [amount] so
  /// callers control the currency symbol per-account.
  final String currencySymbol;

  /// True hides the value as "••••••" (see class doc for the a11y behaviour).
  final bool hidden;

  /// When non-null, an eye icon button is shown to toggle [hidden].
  /// The button is a full 48dp touch target with a tooltip.
  final VoidCallback? onToggleHidden;

  /// Small caption above the amount, e.g. "Available balance".
  final String label;

  /// How the column aligns its children (start = left-aligned default).
  final CrossAxisAlignment alignment;

  /// Formats the amount with thousands separators and 2 decimal places:
  /// 2486.35 → "2,486.35", -42.5 → "-42.50".
  /// (Home-grown on purpose: the intl package would also work, but this
  /// keeps the UI package dependency-free.)
  String get _formatted {
    final sign = amount < 0 ? '-' : '';
    final abs = amount.abs();
    final grouped = abs.toStringAsFixed(2).replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+\.)'),
          (m) => '${m[1]},',
        );
    return '$sign$currencySymbol$grouped';
  }

  @override
  Widget build(BuildContext context) {
    // Tokens + theme text styles — no raw colours in this widget.
    final c = AppColors.of(context);
    final tt = Theme.of(context).textTheme;

    // What is drawn on screen: real value, or bullets when hidden.
    final valueText = hidden ? '••••••' : _formatted;

    return Column(
      crossAxisAlignment: alignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Caption row: label on the left, optional eye toggle on the right.
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                style: tt.bodySmall?.copyWith(color: c.muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onToggleHidden != null)
              IconButton(
                // Tooltip doubles as the button's accessible name.
                tooltip: hidden ? 'Show balance' : 'Hide balance',
                onPressed: onToggleHidden,
                // Outlined eye icons per the icon-style rule.
                icon: Icon(
                  hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 22,
                ),
                // Explicit 48dp minimum — never shrink touch targets.
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                padding: EdgeInsets.zero,
              ),
          ],
        ),
        // The amount itself. Semantics carries the meaningful label
        // ("Available balance $2,486.35" or "Available balance hidden");
        // ExcludeSemantics stops the raw Text from being read separately.
        Semantics(
          label: hidden ? '$label hidden' : '$label $valueText',
          child: ExcludeSemantics(
            child: Text(
              valueText,
              key: const ValueKey('amount-value'),
              style: tt.displaySmall?.copyWith(fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }
}