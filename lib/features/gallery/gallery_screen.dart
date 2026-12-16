import 'package:flutter/material.dart';
import 'package:mcf_ui/mcf_ui.dart';

import '../../state/app_state.dart';

/// Component gallery: every shared component in its main states.
/// Use the theme segmented control (or dashboard appearance) to view the
/// same states in light and dark; the two preview cards at the top pin
/// light/dark themes explicitly.
class ComponentGalleryScreen extends StatefulWidget {
  const ComponentGalleryScreen({super.key, required this.state});
  final AppState state;

  @override
  State<ComponentGalleryScreen> createState() => _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState extends State<ComponentGalleryScreen> {
  String _segment = 'one';
  String _code = '';
  bool _hidden = false;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Component gallery')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          _heading(tt, 'Theme'),
          ListenableBuilder(
            listenable: widget.state,
            builder: (ctx, _) => McfSegmentedControl<ThemeMode>(
              semanticLabel: 'Gallery theme',
              options: const [
                McfSegmentOption(value: ThemeMode.system, label: 'System'),
                McfSegmentOption(value: ThemeMode.light, label: 'Light'),
                McfSegmentOption(value: ThemeMode.dark, label: 'Dark'),
              ],
              selected: widget.state.themeMode,
              onChanged: widget.state.setThemeMode,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Switch Light/Dark above to see every state below in that theme. '
            'System follows the device setting.',
            style: tt.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'Both themes preview'),
          Row(
            children: [
              Expanded(
                child: _themedPreview(context, Brightness.light, 'Light'),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: _themedPreview(context, Brightness.dark, 'Dark')),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'Buttons'),
          McfButton(label: 'Primary', onPressed: () {}),
          const SizedBox(height: AppSpacing.sm),
          McfButton(
            label: 'Secondary',
            variant: McfButtonVariant.secondary,
            onPressed: () {},
          ),
          const SizedBox(height: AppSpacing.sm),
          McfButton(
            label: 'Outlined',
            variant: McfButtonVariant.outlined,
            onPressed: () {},
          ),
          const SizedBox(height: AppSpacing.sm),
          McfButton(
            label: 'Destructive',
            variant: McfButtonVariant.destructive,
            onPressed: () {},
          ),
          const SizedBox(height: AppSpacing.sm),
          McfButton(
            label: 'Text button',
            variant: McfButtonVariant.text,
            onPressed: () {},
          ),
          const SizedBox(height: AppSpacing.sm),
          const McfButton(label: 'Disabled', onPressed: null),
          const SizedBox(height: AppSpacing.sm),
          McfButton(label: 'Loading', isLoading: true, onPressed: () {}),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'Wallet button'),
          const McfWalletButton(
            platform: WalletPlatform.apple,
            onPressed: _noop,
          ),
          const SizedBox(height: AppSpacing.sm),
          const McfWalletButton(
            platform: WalletPlatform.google,
            onPressed: _noop,
          ),
          const SizedBox(height: AppSpacing.sm),
          const McfWalletButton(alreadyAdded: true, onPressed: null),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'Amount display'),
          McfAmountDisplay(
            amount: 2486.35,
            currencySymbol: r'$',
            hidden: _hidden,
            onToggleHidden: () => setState(() => _hidden = !_hidden),
          ),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'Status chips'),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              McfStatusChip(label: 'Verified', tone: McfChipTone.success),
              McfStatusChip(label: 'Pending', tone: McfChipTone.warning),
              McfStatusChip(label: 'Failed', tone: McfChipTone.error),
              McfStatusChip(label: 'In progress', tone: McfChipTone.info),
              McfStatusChip(label: 'Not started', tone: McfChipTone.neutral),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'Card tile'),
          McfCardTile(
            brand: 'Visa',
            last4: '4242',
            holderName: 'TINASHE MOYO',
            statusLabel: 'Active',
            walletLabel: 'In wallet',
            onTap: () {},
          ),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'List row'),
          const McfListRow(
            title: 'Shoprite Harare',
            subtitle: 'Card purchase · 12 Dec 2026',
            leading: Icon(Icons.shopping_bag_outlined),
          ),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'Segmented control'),
          McfSegmentedControl<String>(
            options: const [
              McfSegmentOption(value: 'one', label: 'One'),
              McfSegmentOption(value: 'two', label: 'Two'),
              McfSegmentOption(value: 'three', label: 'Three'),
            ],
            selected: _segment,
            onChanged: (v) => setState(() => _segment = v),
          ),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'Code input'),
          McfCodeInput(
            onChanged: (v) => setState(() => _code = v),
            errorText: _code == '000000' ? 'That code is incorrect.' : null,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('Entered: ${_code.isEmpty ? '—' : _code}', style: tt.bodySmall),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'Camera frame — document'),
          McfCameraFrame(
            aspectRatio: 4 / 3,
            guideLabel: 'Align your document here',
            child: ColoredBox(
              color: AppColors.of(context).surfaceAlt,
              child: const Center(child: Icon(Icons.badge_outlined, size: 48)),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'Camera frame — face oval'),
          McfCameraFrame(
            shape: McfCameraFrameShape.faceOval,
            aspectRatio: 4 / 3,
            guideLabel: 'Centre your face in the oval',
            child: ColoredBox(
              color: AppColors.of(context).surfaceAlt,
              child: const Center(child: Icon(Icons.face_outlined, size: 48)),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'Step indicator'),
          const McfStepIndicator(
            labels: ['Document', 'Capture', 'Selfie', 'Done'],
            currentIndex: 1,
          ),
          const SizedBox(height: AppSpacing.xl),
          _heading(tt, 'Skeleton'),
          const McfSkeletonCard(),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  static void _noop() {}

  Widget _heading(TextTheme tt, String text) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(text, style: tt.titleMedium),
  );

  Widget _themedPreview(
    BuildContext context,
    Brightness brightness,
    String label,
  ) {
    final theme = buildMcfTheme(brightness);
    return Theme(
      data: theme,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          border: Border.all(color: theme.colorScheme.outline),
          borderRadius: AppRadii.large,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            const McfStatusChip(label: 'Verified', tone: McfChipTone.success),
            const SizedBox(height: AppSpacing.sm),
            McfAmountDisplay(amount: 1200, currencySymbol: r'$'),
          ],
        ),
      ),
    );
  }
}
