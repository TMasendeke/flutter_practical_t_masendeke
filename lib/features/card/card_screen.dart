import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mcf_ui/mcf_ui.dart';

import '../../core/auth_service.dart';
import '../../core/debug_config.dart';
import '../../core/formatters.dart';
import '../../state/app_state.dart';
import '../wallet/wallet_flow_screen.dart';

/// Card details. PAN/CVV are masked by default; revealing them requires
/// device authentication and auto-hides after 30 seconds. Nothing about
/// the PAN/CVV is ever logged.
class CardScreen extends StatefulWidget {
  const CardScreen({
    super.key,
    required this.state,
    required this.debug,
    this.authService,
  });

  final AppState state;
  final DebugConfig debug;
  final DeviceAuthService? authService;

  @override
  State<CardScreen> createState() => _CardScreenState();
}

class _CardScreenState extends State<CardScreen> with WidgetsBindingObserver {
  DeviceAuthService? _auth;
  bool _revealed = false;
  bool _frozen = false;
  bool _busy = false;
  int _secondsLeft = 30;
  Timer? _timer;
  bool _obscuredBySwitcher = false;

  DeviceAuthService get _authService =>
      _auth ??= widget.authService ?? LocalDeviceAuthService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Hide details in the app switcher / when backgrounded (iOS has no
    // FLAG_SECURE equivalent; Android also sets FLAG_SECURE — see README).
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _hide();
      if (mounted) setState(() => _obscuredBySwitcher = true);
    } else if (state == AppLifecycleState.resumed) {
      if (mounted) setState(() => _obscuredBySwitcher = false);
    }
  }

  void _hide() {
    _timer?.cancel();
    if (_revealed) {
      _revealed = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _showDetails() async {
    setState(() => _busy = true);
    final outcome = await _authService.authenticate(
      'Confirm it’s you to view your card details',
    );
    if (!mounted) return;
    setState(() => _busy = false);

    switch (outcome) {
      case AuthOutcome.success:
        _reveal();
      case AuthOutcome.failed:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Authentication failed. Card details stay hidden.'),
          ),
        );
      case AuthOutcome.unavailable:
        await _demoPasscodeDialog();
    }
  }

  Future<void> _demoPasscodeDialog() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm to view card'),
        content: const Text(
          'Biometric sign-in isn’t available on this device or simulator. '
          'In production this step uses your device passcode. For this demo, '
          'confirm to simulate entering it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Use demo passcode'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) _reveal();
  }

  void _reveal() {
    setState(() {
      _revealed = true;
      _secondsLeft = 30;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) _hide();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final tt = Theme.of(context).textTheme;
    final card = widget.state.card;
    if (card == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Card details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final inWallet = widget.state.isInWallet;
    final eligible =
        card.eligibleForWallet &&
        widget.state.walletStatus != WalletStatus.notEligible;

    return Scaffold(
      appBar: AppBar(title: const Text('Card details')),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              McfCardTile(
                brand: card.brand,
                last4: card.last4,
                holderName: card.holderName,
                statusLabel: _frozen ? 'Frozen' : 'Active',
                statusTone: _frozen ? McfChipTone.warning : McfChipTone.success,
                walletLabel: inWallet
                    ? 'In wallet'
                    : (eligible ? 'Not in wallet' : 'Wallet not eligible'),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Card details', style: tt.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: AppRadii.large,
                  border: Border.all(color: c.outline.withValues(alpha: 0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _detailRow(
                      tt,
                      'Card number',
                      _revealed
                          ? AppFormatters.groupPan(card.pan)
                          : '•••• •••• •••• ${card.last4}',
                    ),
                    const Divider(height: 24),
                    _detailRow(
                      tt,
                      'Expiry',
                      _revealed
                          ? AppFormatters.expiryLabel(
                              card.expiryMonth,
                              card.expiryYear,
                            )
                          : '••/••',
                    ),
                    const Divider(height: 24),
                    _detailRow(tt, 'CVV', _revealed ? card.cvv : '•••'),
                    if (_revealed) ...[
                      const SizedBox(height: AppSpacing.md),
                      Semantics(
                        label:
                            'Card details will hide in $_secondsLeft seconds',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hiding in ${_secondsLeft}s',
                              style: tt.bodySmall?.copyWith(color: c.warning),
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: AppRadii.pillShape,
                              child: LinearProgressIndicator(
                                value: (_secondsLeft / 30).clamp(0.0, 1.0),
                                minHeight: 5,
                                backgroundColor: c.surfaceAlt,
                                color: c.warning,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (!_revealed)
                McfButton(
                  label: 'Show card details',
                  icon: Icons.lock_outline,
                  isLoading: _busy,
                  onPressed: _busy ? null : _showDetails,
                )
              else
                McfButton(
                  label: 'Hide card details',
                  icon: Icons.visibility_off_outlined,
                  variant: McfButtonVariant.outlined,
                  onPressed: _hide,
                ),
              const SizedBox(height: AppSpacing.xl),
              Text('Card controls', style: tt.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: c.outline.withValues(alpha: 0.35)),
                  borderRadius: AppRadii.large,
                ),
                child: SwitchListTile(
                  secondary: const Icon(Icons.ac_unit_outlined),
                  title: const Text('Freeze card'),
                  subtitle: Text(
                    _frozen
                        ? 'Card is frozen. Unfreeze to use it again.'
                        : 'Temporarily block this card.',
                    style: tt.bodySmall,
                  ),
                  value: _frozen,
                  onChanged: (v) => setState(() => _frozen = v),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Wallet', style: tt.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              if (!eligible && !inWallet)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: c.warningContainer,
                    borderRadius: AppRadii.large,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_outlined,
                        color: c.onWarningContainer,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          'This card isn’t eligible to be added to a wallet. '
                          'Contact support if you think this is a mistake.',
                          style: tt.bodyMedium?.copyWith(
                            color: c.onWarningContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                McfWalletButton(
                  alreadyAdded: inWallet,
                  onPressed: inWallet
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => WalletFlowScreen(
                              state: widget.state,
                              debug: widget.debug,
                            ),
                          ),
                        ),
                ),
              if (inWallet)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    'This card is already in your wallet, so it can’t be added again.',
                    style: tt.bodySmall?.copyWith(color: c.muted),
                  ),
                ),
            ],
          ),
          if (_obscuredBySwitcher)
            Positioned.fill(
              child: ColoredBox(
                color: c.background,
                child: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Text(
                      'Card details hidden',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _detailRow(TextTheme tt, String label, String value) {
    return Row(
      children: [
        Expanded(child: Text(label, style: tt.bodySmall)),
        Flexible(
          child: Text(value, style: tt.titleSmall, textAlign: TextAlign.end),
        ),
      ],
    );
  }
}
