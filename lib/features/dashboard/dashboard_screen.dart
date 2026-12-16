import 'package:flutter/material.dart';
import 'package:mcf_ui/mcf_ui.dart';

import '../../core/auth_service.dart';
import '../../core/debug_config.dart';
import '../../core/formatters.dart';
import '../../state/app_state.dart';
import '../../widgets/debug_sheet.dart';
import '../card/card_screen.dart';
import '../gallery/gallery_screen.dart';
import '../identity/identity_flow_screen.dart';
import '../wallet/wallet_flow_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.state,
    required this.debug,
    this.authService,
  });

  final AppState state;
  final DebugConfig debug;
  final DeviceAuthService? authService;

  McfChipTone get _identityTone => switch (state.identityStatus) {
    IdentityStatus.verified => McfChipTone.success,
    IdentityStatus.inProgress => McfChipTone.info,
    IdentityStatus.failed => McfChipTone.error,
    IdentityStatus.notStarted => McfChipTone.warning,
  };

  String get _identityLabel => switch (state.identityStatus) {
    IdentityStatus.verified => 'Identity verified',
    IdentityStatus.inProgress => 'Identity in progress',
    IdentityStatus.failed => 'Identity failed — retry',
    IdentityStatus.notStarted => 'Identity not verified',
  };

  McfChipTone get _walletTone => switch (state.walletStatus) {
    WalletStatus.added => McfChipTone.success,
    WalletStatus.adding => McfChipTone.info,
    WalletStatus.failed => McfChipTone.error,
    WalletStatus.notEligible => McfChipTone.warning,
    WalletStatus.notAdded => McfChipTone.neutral,
  };

  String get _walletLabel => switch (state.walletStatus) {
    WalletStatus.added => 'In wallet',
    WalletStatus.adding => 'Adding to wallet…',
    WalletStatus.failed => 'Wallet add failed',
    WalletStatus.notEligible => 'Not eligible for wallet',
    WalletStatus.notAdded => 'Not in wallet',
  };

  void _openIdentity(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => IdentityFlowScreen(state: state, debug: debug),
      ),
    );
  }

  void _openCard(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CardScreen(state: state, debug: debug, authService: authService),
      ),
    );
  }

  void _openWallet(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WalletFlowScreen(state: state, debug: debug),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final c = AppColors.of(context);
        final tt = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(
            title: const Text('WireMit'),
            actions: [
              IconButton(
                tooltip: 'Debug switches',
                icon: const Icon(Icons.bug_report_outlined),
                onPressed: () =>
                    showDebugSheet(context, debug: debug, state: state),
              ),
            ],
          ),
          body: _body(context, c, tt),
        );
      },
    );
  }

  Widget _body(BuildContext context, AppColors c, TextTheme tt) {
    if (state.phase == DashboardPhase.loading && state.data == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.screenPadding),
        child: SingleChildScrollView(child: McfSkeletonCard()),
      );
    }
    if (state.phase == DashboardPhase.error && state.data == null) {
      return _errorPanel(context, c, tt, fullScreen: true);
    }
    final customer = state.customer!;
    final card = state.card!;
    return RefreshIndicator(
      onRefresh: state.refresh,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.md,
              AppSpacing.screenPadding,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hello, ${customer.firstName}', style: tt.headlineSmall),
                  const SizedBox(height: 2),
                  Text(
                    '${customer.city}, ${customer.country} · ${customer.accountNumberMasked}',
                    style: tt.bodySmall?.copyWith(color: c.muted),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (state.errorMessage != null) ...[
                    _inlineError(context, c, tt),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: AppRadii.large,
                      border: Border.all(
                        color: c.outline.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        McfAmountDisplay(
                          amount: customer.balance,
                          currencySymbol: r'$',
                          hidden: state.hideBalance,
                          onToggleHidden: state.toggleHideBalance,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            InkWell(
                              onTap: () => _openIdentity(context),
                              borderRadius: AppRadii.pillShape,
                              child: McfStatusChip(
                                label: _identityLabel,
                                tone: _identityTone,
                                icon: Icons.badge_outlined,
                              ),
                            ),
                            InkWell(
                              onTap: () => _openWallet(context),
                              borderRadius: AppRadii.pillShape,
                              child: McfStatusChip(
                                label: _walletLabel,
                                tone: _walletTone,
                                icon: Icons.account_balance_wallet_outlined,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (state.identityStatus != IdentityStatus.verified)
                          McfButton(
                            label: state.identityStatus == IdentityStatus.failed
                                ? 'Retry identity verification'
                                : 'Verify your identity',
                            icon: Icons.badge_outlined,
                            onPressed: () => _openIdentity(context),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  McfCardTile(
                    brand: card.brand,
                    last4: card.last4,
                    holderName: card.holderName,
                    statusLabel: card.status == 'active'
                        ? 'Active'
                        : card.status,
                    walletLabel: state.isInWallet
                        ? 'In wallet'
                        : (state.walletStatus == WalletStatus.notEligible
                              ? 'Wallet not eligible'
                              : 'Not in wallet'),
                    onTap: () => _openCard(context),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Appearance', style: tt.titleSmall),
                  const SizedBox(height: AppSpacing.sm),
                  McfSegmentedControl<ThemeMode>(
                    semanticLabel: 'Theme',
                    options: const [
                      McfSegmentOption(
                        value: ThemeMode.system,
                        label: 'System',
                        icon: Icons.brightness_auto_outlined,
                      ),
                      McfSegmentOption(
                        value: ThemeMode.light,
                        label: 'Light',
                        icon: Icons.light_mode_outlined,
                      ),
                      McfSegmentOption(
                        value: ThemeMode.dark,
                        label: 'Dark',
                        icon: Icons.dark_mode_outlined,
                      ),
                    ],
                    selected: state.themeMode,
                    onChanged: state.setThemeMode,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: c.outline.withValues(alpha: 0.35),
                      ),
                      borderRadius: AppRadii.large,
                    ),
                    child: Column(
                      children: [
                        McfListRow(
                          title: 'Component gallery',
                          subtitle: 'Every shared component, light & dark',
                          leading: const Icon(Icons.widgets_outlined),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ComponentGalleryScreen(state: state),
                            ),
                          ),
                        ),
                        McfListRow(
                          title: 'Debug switches',
                          subtitle:
                              'Force failure, empty and not-eligible states',
                          leading: const Icon(Icons.bug_report_outlined),
                          onTap: () => showDebugSheet(
                            context,
                            debug: debug,
                            state: state,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: Text('Recent activity', style: tt.titleMedium),
                      ),
                      Text(
                        '${state.activity.length} items',
                        style: tt.bodySmall?.copyWith(color: c.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            ),
          ),
          if (state.activity.isEmpty)
            const SliverToBoxAdapter(child: _EmptyActivity())
          else
            SliverPadding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              sliver: SliverList.builder(
                itemCount: state.activity.length,
                itemBuilder: (context, i) {
                  final item = state.activity[i];
                  final credit = item.amount >= 0;
                  return McfListRow(
                    title: item.merchant,
                    subtitle:
                        '${item.note} · ${AppFormatters.dateLabel(item.date)}',
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: credit ? c.successContainer : c.surfaceAlt,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        credit
                            ? Icons.arrow_downward_outlined
                            : Icons.arrow_upward_outlined,
                        color: credit ? c.onSuccessContainer : c.onSurface,
                        size: 20,
                      ),
                    ),
                    trailing: Flexible(
                      child: Text(
                        AppFormatters.signedCurrency(item.amount),
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.bodyMedium?.copyWith(
                          color: credit ? c.success : c.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    semanticLabel:
                        '${item.merchant}, ${AppFormatters.signedCurrency(item.amount)}, ${item.note}',
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _inlineError(BuildContext context, AppColors c, TextTheme tt) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.errorContainer,
        borderRadius: AppRadii.medium,
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: c.onErrorContainer),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              state.errorMessage!,
              style: tt.bodySmall?.copyWith(color: c.onErrorContainer),
            ),
          ),
          TextButton(onPressed: state.load, child: const Text('Retry')),
        ],
      ),
    );
  }

  Widget _errorPanel(
    BuildContext context,
    AppColors c,
    TextTheme tt, {
    required bool fullScreen,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_outlined, size: 56, color: c.error),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Couldn’t load your account',
              style: tt.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              state.errorMessage ?? 'Please try again.',
              style: tt.bodyMedium?.copyWith(color: c.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            McfButton(
              label: 'Retry',
              icon: Icons.refresh_outlined,
              onPressed: state.load,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyActivity extends StatelessWidget {
  const _EmptyActivity();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.xxl,
        horizontal: AppSpacing.xl,
      ),
      child: Column(
        children: [
          Icon(Icons.receipt_long_outlined, size: 52, color: c.muted),
          const SizedBox(height: AppSpacing.md),
          Text('No activity yet', style: tt.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'When you spend or receive money, it will appear here. Pull to refresh.',
            style: tt.bodyMedium?.copyWith(color: c.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
