import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens.dart';

/// Six-digit one-time code input.
/// A single (visually hidden) text field drives six boxes — this gives one
/// clear semantics node, working autofill, and predictable test entry.
///
/// Why one hidden field instead of six real fields?
/// - Screen readers get ONE labelled field, not six confusing boxes.
/// - SMS autofill (AutofillHints.oneTimeCode) fills it in one go.
/// - Widget tests can `enterText` into a single field deterministically.
class McfCodeInput extends StatefulWidget {
  const McfCodeInput({
    super.key,
    required this.onChanged,
    this.onCompleted,
    this.errorText,
    this.enabled = true,
    this.autofocus = false,
    this.semanticLabel = 'One-time code, six digits',
  });

  /// Called on every keystroke with the digits typed so far (0–6 chars).
  /// The parent enables its Verify button only when length == 6.
  final ValueChanged<String> onChanged;

  /// Called once when the 6th digit lands (parent may auto-submit).
  final ValueChanged<String>? onCompleted;

  /// Error shown below the boxes (also announced via liveRegion so screen
  /// readers hear "incorrect code" without the user hunting for it).
  /// Null/empty = no error.
  final String? errorText;

  /// False disables typing AND the tap-to-focus gesture.
  final bool enabled;

  /// True focuses the hidden field when the screen opens (OTP screens).
  final bool autofocus;

  /// Screen-reader label for the single hidden text field.
  final String semanticLabel;

  @override
  State<McfCodeInput> createState() => _McfCodeInputState();
}

class _McfCodeInputState extends State<McfCodeInput> {
  // The single source of truth for the digits. The boxes are pure display:
  // they render characters from this controller's text.
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();

  // Remembers the last completed code so onCompleted fires once per entry,
  // not on every rebuild/keystroke after the 6th digit.
  String _last = '';

  @override
  void dispose() {
    // Always dispose controllers/nodes we create — leaks show up as
    // test failures ("Timer/controller still pending") otherwise.
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Sanitise + propagate every change:
  /// - strips non-digits (paste of "12-34-56" still works)
  /// - caps at 6 digits
  /// - rewrites the controller value if sanitising changed it, keeping
  ///   the cursor at the end
  /// - notifies parent, fires onCompleted exactly once at 6 digits
  void _handle(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '').characters.take(6).join();
    if (digits != value) {
      _controller.value = TextEditingValue(
        text: digits,
        selection: TextSelection.collapsed(offset: digits.length),
      );
    }
    widget.onChanged(digits);
    if (digits.length == 6 && digits != _last) {
      widget.onCompleted?.call(digits);
    }
    _last = digits;
    setState(() {}); // rebuild boxes to show the new digit
  }

  @override
  Widget build(BuildContext context) {
    // Tokens + text style for the digit glyphs.
    final c = AppColors.of(context);
    final tt = Theme.of(context).textTheme;

    // Error present? (drives red borders + the message row below)
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    // Current digits (the boxes mirror this string).
    final value = _controller.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: widget.semanticLabel,
          textField: true,
          child: GestureDetector(
            // Tapping anywhere on the boxes focuses the hidden field.
            onTap: widget.enabled ? _focus.requestFocus : null,
            child: Stack(
              children: [
                // The hidden field: invisible (opacity 0) but fully
                // functional — keyboard, autofill, tests all talk to it.
                // counterText '' hides the "6/6" length counter.
                Opacity(
                  opacity: 0,
                  child: TextField(
                    key: const ValueKey('code-input-field'),
                    controller: _controller,
                    focusNode: _focus,
                    enabled: widget.enabled,
                    autofocus: widget.autofocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    autofillHints: const [AutofillHints.oneTimeCode],
                    onChanged: _handle,
                    decoration: const InputDecoration(counterText: ''),
                  ),
                ),
                // The six visible boxes, layered exactly over the field.
                // IgnorePointer: taps pass through to the gesture above.
                Positioned.fill(
                  child: IgnorePointer(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (int i = 0; i < 6; i++)
                          Container(
                            width: 48,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.surface,
                              borderRadius: AppRadii.medium,
                              border: Border.all(
                                // Border priority: error (red, 2px) >
                                // current caret box (primary, 2px) > idle.
                                color: hasError
                                    ? c.error
                                    : (i == value.length && _focus.hasFocus
                                        ? c.primary
                                        : c.outlineStrong),
                                width: (i == value.length && _focus.hasFocus) || hasError ? 2 : 1,
                              ),
                            ),
                            // Digit for this box, or empty if not typed yet.
                            child: Text(
                              i < value.length ? value[i] : '',
                              style: tt.headlineSmall
                                  ?.copyWith(color: c.onSurface),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Error row: only rendered when there is an error. liveRegion
        // makes screen readers announce it immediately when it appears.
        if (hasError) ...[
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            liveRegion: true,
            label: widget.errorText!,
            child: Row(
              children: [
                Icon(Icons.error_outline, size: 18, color: c.error),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.errorText!,
                    style: tt.bodySmall?.copyWith(color: c.error),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}