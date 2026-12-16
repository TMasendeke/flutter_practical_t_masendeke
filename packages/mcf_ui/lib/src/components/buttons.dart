import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../tokens.dart';

/// Visual variants for [McfButton].
/// - primary: filled with the primary token (main call-to-action)
/// - secondary: filled tonal, for secondary actions on the same screen
/// - outlined: bordered, for cancel-type actions
/// - destructive: filled error colour (e.g. delete/freeze-danger actions)
/// - text: borderless, for low-emphasis actions like "Not now"
enum McfButtonVariant { primary, secondary, outlined, destructive, text }

/// Primary reusable button. Minimum 48dp touch target, loading + disabled
/// states, optional leading outlined icon.
///
/// Accessibility: the visible label is also the semantics label unless
/// [semanticLabel] overrides it (used when the visible text is ambiguous,
/// e.g. a lone "Continue" whose purpose is clearer to screen readers).
class McfButton extends StatelessWidget {
  const McfButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = McfButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expanded = true,
    this.semanticLabel,
  });

  /// Visible button text. Also becomes the "Please wait…" text while loading.
  final String label;

  /// Null disables the button (greyed out, not tappable).
  final VoidCallback? onPressed;

  /// Which colours/style to use — see [McfButtonVariant].
  final McfButtonVariant variant;

  /// Optional leading icon (our icon style is Material *_outlined only).
  final IconData? icon;

  /// When true: shows a spinner, disables taps, label becomes "Please wait…".
  /// Use for short async actions (submitting, verifying) so users can't
  /// double-tap and submit twice.
  final bool isLoading;

  /// True (default) = full-width button, the common case on mobile screens.
  /// False = sizes to content (e.g. inside a row next to another button).
  final bool expanded;

  /// Optional screen-reader label when [label] alone is not descriptive.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    // Read semantic tokens once — this widget never uses raw hex colours.
    final c = AppColors.of(context);

    // A button is only enabled when it has a callback AND is not loading.
    // (`enabled` is also what we announce to screen readers below.)
    final enabled = onPressed != null && !isLoading;

    // The button's contents: [spinner OR icon] + label.
    // The label is Flexible+ellipsised so long text can never overflow
    // the button on narrow phones or at 200% text scaling.
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          // Spinner colour must contrast with the button background:
          // on-primary for filled primary/destructive, primary otherwise.
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: variant == McfButtonVariant.primary ||
                      variant == McfButtonVariant.destructive
                  ? c.onPrimary
                  : c.primary,
            ),
          )
        else if (icon != null) ...[
          Icon(icon, size: 20),
          const SizedBox(width: AppSpacing.sm),
        ],
        // Gap between spinner and text while loading (icon case adds its own).
        if (isLoading) const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            isLoading ? 'Please wait…' : label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    // Pick the concrete Material button type per variant.
    // Disabled colours (surfaceAlt/muted) are tokens too, so disabled
    // buttons also pass contrast expectations in both themes.
    Widget button;
    switch (variant) {
      case McfButtonVariant.primary:
        button = FilledButton(
          onPressed: enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: c.primary,
            foregroundColor: c.onPrimary,
            disabledBackgroundColor: c.surfaceAlt,
            disabledForegroundColor: c.muted,
          ),
          child: child,
        );
      case McfButtonVariant.destructive:
        button = FilledButton(
          onPressed: enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: c.error,
            foregroundColor: c.onError,
            disabledBackgroundColor: c.surfaceAlt,
            disabledForegroundColor: c.muted,
          ),
          child: child,
        );
      case McfButtonVariant.secondary:
        button = FilledButton.tonal(
          onPressed: enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: c.primaryContainer,
            foregroundColor: c.onPrimaryContainer,
            disabledBackgroundColor: c.surfaceAlt,
            disabledForegroundColor: c.muted,
          ),
          child: child,
        );
      case McfButtonVariant.outlined:
        button = OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: OutlinedButton.styleFrom(
            foregroundColor: c.onSurface,
            side: BorderSide(color: c.outlineStrong),
            disabledForegroundColor: c.muted,
          ),
          child: child,
        );
      case McfButtonVariant.text:
        button = TextButton(
          onPressed: enabled ? onPressed : null,
          style: TextButton.styleFrom(foregroundColor: c.primary),
          child: child,
        );
    }

    // Wrap in Semantics so screen readers announce button + state + label
    // exactly once. ExcludeSemantics prevents the inner button from also
    // announcing itself (which would read everything twice).
    final semantics = Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel ?? label,
      child: ExcludeSemantics(child: button),
    );

    // Full-width by default; shrink-to-fit when `expanded` is false.
    return expanded ? SizedBox(width: double.infinity, child: semantics) : semantics;
  }
}

/// Which wallet a [McfWalletButton] refers to.
/// Kept explicit (instead of sniffing the platform everywhere) so the
/// gallery and tests can show both variants on any device.
enum WalletPlatform { apple, google }

/// Platform-appropriate wallet button following Apple/Google wording guidance:
/// iOS → "Add to Apple Wallet"; Android/other → "Add to Google Wallet".
/// Uses a neutral icon (not the trademarked logo artwork) + accessible label.
class McfWalletButton extends StatelessWidget {
  const McfWalletButton({
    super.key,
    required this.onPressed,
    this.platform,
    this.isLoading = false,
    this.alreadyAdded = false,
  });

  /// Tap handler. Ignored while loading or when [alreadyAdded] is true.
  final VoidCallback? onPressed;

  /// Force Apple/Google wording. Null = decide from the host platform.
  final WalletPlatform? platform;

  /// Shows a spinner and disables taps (used during "Adding…" progress).
  final bool isLoading;

  /// True once the card is in the wallet: the button becomes a disabled
  /// "In your wallet" confirmation so we never offer to add it twice.
  final bool alreadyAdded;

  // Resolve the effective platform: explicit override wins, otherwise
  // iOS devices get Apple wording and everything else gets Google wording.
  WalletPlatform get _resolved =>
      platform ??
      (defaultTargetPlatform == TargetPlatform.iOS
          ? WalletPlatform.apple
          : WalletPlatform.google);

  // Visible label. The already-added state has its own wording so the
  // outcome of the wallet flow is obvious at a glance.
  String get label {
    if (alreadyAdded) return 'In your wallet';
    return _resolved == WalletPlatform.apple ? 'Add to Apple Wallet' : 'Add to Google Wallet';
  }

  @override
  Widget build(BuildContext context) {
    // Semantic tokens: wallet button colours invert per theme
    // (black-on-light-theme wallet style, white-on-dark), both 21:1.
    final c = AppColors.of(context);

    // Enabled only with a callback, not loading, and not already added.
    final enabled = onPressed != null && !isLoading && !alreadyAdded;

    // Screen-reader label is more explicit than the visible text:
    // "Add card to Apple Wallet" / "Card already in wallet".
    final semanticLabel = alreadyAdded
        ? 'Card already in wallet'
        : (_resolved == WalletPlatform.apple
            ? 'Add card to Apple Wallet'
            : 'Add card to Google Wallet');

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          key: const ValueKey('wallet-button'),
          onPressed: enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: c.walletButtonBackground,
            foregroundColor: c.walletButtonForeground,
            // Already-added uses the success container colours so the
            // "done" state reads as positive, not just disabled/grey.
            disabledBackgroundColor:
                alreadyAdded ? c.successContainer : c.surfaceAlt,
            disabledForegroundColor:
                alreadyAdded ? c.onSuccessContainer : c.muted,
            minimumSize: const Size(48, 54),
            shape: RoundedRectangleBorder(borderRadius: AppRadii.medium),
          ),
          // Icon: spinner while adding, check when already in wallet,
          // neutral wallet outline otherwise. Outlined style per spec.
          icon: isLoading
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: c.walletButtonForeground,
                  ),
                )
              : Icon(alreadyAdded ? Icons.check_circle_outline : Icons.account_balance_wallet_outlined,
                  size: 22),
          label: Text(alreadyAdded ? 'In your wallet' : label),
        ),
      ),
    );
  }
}