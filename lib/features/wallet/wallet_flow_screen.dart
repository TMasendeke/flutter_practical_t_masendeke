import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mcf_ui/mcf_ui.dart';

import '../../core/debug_config.dart';
import '../../core/validators.dart';
import '../../state/app_state.dart';

enum _WalletStep {
  summary,
  terms,
  otp,
  processing,
  success,
  failure,
  notEligible,
}

/// Add-to-wallet flow: summary → terms → one-time code → progress →
/// success/failure. Platform wording follows Apple/Google guidance.
/// Demo rule (from the brief): any 6-digit code except `000000` is accepted;
/// three wrong (`000000`) attempts fail the flow.
class WalletFlowScreen extends StatefulWidget {
  const WalletFlowScreen({super.key, required this.state, required this.debug});

  final AppState state;
  final DebugConfig debug;

  @override
  State<WalletFlowScreen> createState() => _WalletFlowScreenState();
}

class _WalletFlowScreenState extends State<WalletFlowScreen> {
  _WalletStep _step = _WalletStep.summary;
  bool _termsAccepted = false;
  String _code = '';
  String? _codeError;
  int _wrongAttempts = 0;
  int _resendSeconds = 30;
  Timer? _resendTimer;

  static const _stepLabels = ['Summary', 'Terms', 'Verify code', 'Done'];

  bool get _isApple => defaultTargetPlatform == TargetPlatform.iOS;
  String get _walletName => _isApple ? 'Apple Wallet' : 'Google Wallet';

  @override
  void initState() {
    super.initState();
    final card = widget.state.card;
    if ((card != null && !card.eligibleForWallet) ||
        widget.debug.cardNotEligible) {
      _step = _WalletStep.notEligible;
      // Defer notification out of the route build phase (see identity flow).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.state.setWalletStatus(WalletStatus.notEligible);
      });
    } else if (widget.state.isInWallet) {
      _step = _WalletStep.success;
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    super.dispose();
  }

  int get _indicatorIndex => switch (_step) {
    _WalletStep.summary => 0,
    _WalletStep.terms => 1,
    _WalletStep.otp || _WalletStep.processing => 2,
    _WalletStep.success => 3,
    _WalletStep.failure => 2,
    _WalletStep.notEligible => 0,
  };

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _resendSeconds--);
      if (_resendSeconds <= 0) t.cancel();
    });
  }

  void _goOtp() {
    setState(() {
      _step = _WalletStep.otp;
      _code = '';
      _codeError = null;
      _wrongAttempts = 0;
    });
    _startResendTimer();
  }

  Future<void> _verify() async {
    final error = OtpValidator.validate(_code);
    if (error != null) {
      final isWrongCode = _code == OtpValidator.rejectedCode;
      if (isWrongCode) {
        _wrongAttempts++;
        if (_wrongAttempts >= OtpValidator.maxAttempts) {
          await widget.state.setWalletStatus(WalletStatus.failed);
          if (mounted) setState(() => _step = _WalletStep.failure);
          return;
        }
        setState(() {
          _codeError =
              'Incorrect code. ${OtpValidator.maxAttempts - _wrongAttempts} attempt(s) left.';
        });
      } else {
        setState(() => _codeError = error);
      }
      return;
    }
    setState(() {
      _codeError = null;
      _step = _WalletStep.processing;
    });
    await widget.state.setWalletStatus(WalletStatus.adding);
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    await widget.state.setWalletStatus(WalletStatus.added);
    unawaited(HapticFeedback.heavyImpact());
    if (mounted) {
      setState(() {
        _step = _WalletStep.success;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final tt = Theme.of(context).textTheme;
    final card = widget.state.card;

    return Scaffold(
      appBar: AppBar(title: Text('Add to $_walletName')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          if (_step != _WalletStep.notEligible)
            McfStepIndicator(
              labels: _stepLabels,
              currentIndex: _indicatorIndex,
            ),
          const SizedBox(height: AppSpacing.xl),
          if (card != null) ...[
            McfCardTile(
              brand: card.brand,
              last4: card.last4,
              holderName: card.holderName,
              walletLabel: widget.state.isInWallet
                  ? 'In $_walletName'
                  : 'Not in $_walletName',
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
          _buildStep(c, tt),
        ],
      ),
    );
  }

  Widget _buildStep(AppColors c, TextTheme tt) {
    switch (_step) {
      case _WalletStep.notEligible:
        return _messagePanel(
          c,
          tt,
          icon: Icons.block_outlined,
          tone: McfChipTone.warning,
          title: 'Card not eligible',
          body:
              'This card can’t be added to $_walletName. It may be expired, '
              'inactive, or not supported yet. Contact support if you need help.',
          actions: [
            McfButton(
              label: 'Back to card',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      case _WalletStep.summary:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add your card to $_walletName', style: tt.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Pay in stores and in apps with your phone using ${_isApple ? 'Apple Pay' : 'Google Pay'}. '
              'Your card number stays private — the wallet uses a device account number instead.',
              style: tt.bodyMedium?.copyWith(color: c.muted),
            ),
            const SizedBox(height: AppSpacing.lg),
            _bullet(
              c,
              tt,
              Icons.contactless_outlined,
              'Tap to pay at supported terminals',
            ),
            _bullet(
              c,
              tt,
              Icons.lock_outline,
              'Protected by your device passcode / biometrics',
            ),
            _bullet(
              c,
              tt,
              Icons.visibility_off_outlined,
              'Merchant never receives your real card number',
            ),
            const SizedBox(height: AppSpacing.xl),
            McfWalletButton(
              onPressed: () => setState(() => _step = _WalletStep.terms),
            ),
            const SizedBox(height: AppSpacing.sm),
            McfButton(
              label: 'Not now',
              variant: McfButtonVariant.text,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      case _WalletStep.terms:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Terms & conditions', style: tt.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Container(
              height: 180,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: AppRadii.large,
                border: Border.all(color: c.outline.withValues(alpha: 0.35)),
              ),
              child: SingleChildScrollView(
                child: Text(
                  'By adding this card to $_walletName you agree to the wallet provider terms '
                  'and to these card terms. Demo text: this is a practical exercise build, '
                  'no real provisioning occurs, and the sample card is a published test PAN. '
                  'The issuer may decline provisioning. You remain responsible for transactions '
                  'made with this device. Remove the card from the wallet if the device is lost.\n\n'
                  'Scroll, read, then tick the box below to continue.',
                  style: tt.bodyMedium?.copyWith(color: c.muted),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Semantics(
              label: 'I agree to the terms and conditions',
              child: CheckboxListTile(
                title: const Text('I agree to the terms and conditions'),
                value: _termsAccepted,
                onChanged: (v) => setState(() => _termsAccepted = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            McfButton(
              label: 'Continue',
              onPressed: _termsAccepted ? _goOtp : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            McfButton(
              label: 'Back',
              variant: McfButtonVariant.text,
              onPressed: () => setState(() => _step = _WalletStep.summary),
            ),
          ],
        );
      case _WalletStep.otp:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Enter the verification code', style: tt.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'We sent a 6-digit code to +263 ••• ••• 678. '
              'Demo: enter any 6-digit code except 000000.',
              style: tt.bodyMedium?.copyWith(color: c.muted),
            ),
            const SizedBox(height: AppSpacing.xl),
            McfCodeInput(
              autofocus: true,
              errorText: _codeError,
              onChanged: (v) {
                setState(() {
                  _code = v;
                  if (_codeError != null) _codeError = null;
                });
              },
              onCompleted: (_) {},
            ),
            const SizedBox(height: AppSpacing.xl),
            McfButton(
              label: 'Verify & add card',
              icon: Icons.verified_outlined,
              onPressed: _code.length == 6 ? _verify : null,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _resendSeconds > 0
                        ? 'Resend code in ${_resendSeconds}s'
                        : 'Didn’t receive a code?',
                    style: tt.bodyMedium?.copyWith(color: c.muted),
                  ),
                ),
                TextButton(
                  onPressed: _resendSeconds <= 0
                      ? () {
                          _startResendTimer();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('A new code has been sent (demo).'),
                            ),
                          );
                        }
                      : null,
                  child: const Text('Resend code'),
                ),
              ],
            ),
          ],
        );
      case _WalletStep.processing:
        return Column(
          children: [
            const SizedBox(height: AppSpacing.xxl),
            const CircularProgressIndicator(),
            const SizedBox(height: AppSpacing.xl),
            Text('Adding your card…', style: tt.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Talking to $_walletName securely. Don’t close this screen.',
              style: tt.bodyMedium?.copyWith(color: c.muted),
              textAlign: TextAlign.center,
            ),
          ],
        );
      case _WalletStep.success:
        return _messagePanel(
          c,
          tt,
          icon: Icons.check_circle_outline,
          tone: McfChipTone.success,
          title: 'Card added',
          body:
              'Your Visa card ending in ${widget.state.card?.last4 ?? ''} is now in '
              '$_walletName. You can use it wherever contactless payments are accepted.',
          actions: [
            McfButton(
              label: 'Done',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      case _WalletStep.failure:
        return _messagePanel(
          c,
          tt,
          icon: Icons.error_outline,
          tone: McfChipTone.error,
          title: 'Couldn’t add your card',
          body:
              'Too many incorrect codes. For security we stopped this attempt. '
              'You can start again — check the code we sent you.',
          actions: [
            McfButton(
              label: 'Try again',
              icon: Icons.refresh_outlined,
              onPressed: _goOtp,
            ),
            const SizedBox(height: AppSpacing.sm),
            McfButton(
              label: 'Back to card',
              variant: McfButtonVariant.outlined,
              onPressed: () async {
                final navigator = Navigator.of(context);
                await widget.state.setWalletStatus(WalletStatus.notAdded);
                navigator.pop();
              },
            ),
          ],
        );
    }
  }

  Widget _bullet(AppColors c, TextTheme tt, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: c.primary, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(text, style: tt.bodyMedium)),
        ],
      ),
    );
  }

  Widget _messagePanel(
    AppColors c,
    TextTheme tt, {
    required IconData icon,
    required McfChipTone tone,
    required String title,
    required String body,
    required List<Widget> actions,
  }) {
    final (Color bg, Color fg) = switch (tone) {
      McfChipTone.success => (c.successContainer, c.onSuccessContainer),
      McfChipTone.error => (c.errorContainer, c.onErrorContainer),
      McfChipTone.warning => (c.warningContainer, c.onWarningContainer),
      _ => (c.infoContainer, c.onInfoContainer),
    };
    return Column(
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Icon(icon, size: 44, color: fg),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(title, style: tt.headlineSmall, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.sm),
        Text(
          body,
          style: tt.bodyMedium?.copyWith(color: c.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xl),
        ...actions,
      ],
    );
  }
}
