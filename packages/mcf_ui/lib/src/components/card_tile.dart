import 'package:flutter/material.dart';

import '../tokens.dart';
import 'status_chip.dart';

/// Visual card tile / list entry for a payment card. PAN is never shown in
/// full here — only brand + last 4.
///
/// Used in two places: the dashboard card preview, and the top of the
/// card details screen. Tapping it (when [onTap] is set) open card details.
class McfCardTile extends StatelessWidget {
  const McfCardTile({
    super.key,
    required this.brand,
    required this.last4,
    required this.holderName,
    this.statusLabel,
    this.statusTone = McfChipTone.success,
    this.walletLabel,
    this.onTap,
  });

  /// Card brand shown big, e.g. "Visa".
  final String brand;

  /// Last 4 digits only — the full PAN must never be passed to this widget.
  final String last4;

  /// Cardholder name printed on the card, e.g. "TINASHE MOYO".
  final String holderName;

  /// Optional status chip text, e.g. "Active" or "Frozen". Null hides it.
  final String? statusLabel;

  /// Tone for the status chip (green for active, amber for frozen, …).
  final McfChipTone statusTone;

  /// Optional wallet chip text, e.g. "In wallet" / "Not in wallet".
  final String? walletLabel;

  /// Tap handler. Also decides whether this tile is announced as a button.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Tokens + text styles — no raw colours in this widget.
    final c = AppColors.of(context);
    final tt = Theme.of(context).textTheme;

    // One combined screen-reader label for the whole tile, so it is read
    // as a single meaningful unit instead of disconnected fragments.
    final semantic = '$brand card ending in $last4, $holderName'
        '${statusLabel != null ? ', $statusLabel' : ''}'
        '${walletLabel != null ? ', $walletLabel' : ''}';

    return Semantics(
      button: onTap != null,
      label: semantic,
      child: Material(
        // Base colour under the gradient (visible if gradient fails to paint).
        color: c.primaryContainer,
        borderRadius: AppRadii.large,
        // InkWell needs a Material ancestor for its ripple — this is it.
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.large,
          child: Container(
            // 48dp minimum keeps the tap target accessible even if the
            // chips row is hidden.
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: AppRadii.large,
              // Diagonal gradient between two token containers — still
              // token colours, so light/dark both pass contrast on text.
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [c.primaryContainer, c.infoContainer],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row: card icon + brand (flexible) + masked number.
                Row(
                  children: [
                    Icon(Icons.credit_card_outlined,
                        color: c.onPrimaryContainer, size: 26),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        brand,
                        // Ellipsise instead of overflowing at 360px / 200% text.
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleMedium
                            ?.copyWith(color: c.onPrimaryContainer),
                      ),
                    ),
                    // Flexible (not plain Text) so the masked number can
                    // shrink instead of pushing the row past the screen
                    // edge at large text sizes — this was a real overflow
                    // bug caught by our 360px/200% widget test.
                    Flexible(
                      child: Text(
                        '•••• $last4',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: tt.titleMedium
                            ?.copyWith(color: c.onPrimaryContainer),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                // Cardholder name, letterspaced like a real printed card.
                Text(
                  holderName,
                  style: tt.bodyMedium?.copyWith(
                    color: c.onPrimaryContainer,
                    letterSpacing: 1.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.sm),
                // Status chips row. Wrap (not Row) so chips flow to a
                // second line on narrow screens instead of overflowing.
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (statusLabel != null)
                      McfStatusChip(label: statusLabel!, tone: statusTone),
                    if (walletLabel != null)
                      McfStatusChip(
                        label: walletLabel!,
                        // Wallet chip is informational (info tone), unless
                        // the label itself says otherwise in future.
                        tone: walletLabel!.toLowerCase().contains('wallet')
                            ? McfChipTone.info
                            : McfChipTone.neutral,
                        icon: Icons.account_balance_wallet_outlined,
                      ),
                    // Affordance that the tile is tappable — shown only
                    // when it actually does something.
                    if (onTap != null)
                      McfStatusChip(
                        label: 'View card',
                        tone: McfChipTone.neutral,
                        icon: Icons.arrow_forward_outlined,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}