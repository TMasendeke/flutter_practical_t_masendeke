import 'package:flutter/material.dart';
import 'package:mcf_ui/mcf_ui.dart';

import '../core/debug_config.dart';
import '../state/app_state.dart';

/// In-app debug panel. Every failure path in the brief is reachable here
/// (repository failure, empty activity, not-eligible card, liveness
/// failure/timeout, camera-denied simulation) plus flow-status resets.
/// Toggling repository failure / empty activity takes effect on next
/// load/pull-to-refresh — the panel says so and offers Apply & reload.
Future<void> showDebugSheet(
  BuildContext context, {
  required DebugConfig debug,
  required AppState state,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => ListenableBuilder(
      listenable: debug,
      builder: (ctx, _) {
        final c = AppColors.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Debug switches',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'For reviewers: force failure states without a special build. '
                    'Repository switches apply on the next load or pull-to-refresh.',
                    style: Theme.of(
                      ctx,
                    ).textTheme.bodySmall?.copyWith(color: c.muted),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _switch(
                    ctx,
                    'Simulate repository failure',
                    debug.simulateRepositoryFailure,
                    (v) => debug.update((d) => d.simulateRepositoryFailure = v),
                  ),
                  _switch(
                    ctx,
                    'Empty activity',
                    debug.emptyActivity,
                    (v) => debug.update((d) => d.emptyActivity = v),
                  ),
                  _switch(
                    ctx,
                    'Card not eligible for wallet',
                    debug.cardNotEligible,
                    (v) => debug.update((d) => d.cardNotEligible = v),
                  ),
                  _switch(
                    ctx,
                    'Liveness should fail',
                    debug.livenessShouldFail,
                    (v) => debug.update((d) => d.livenessShouldFail = v),
                  ),
                  _switch(
                    ctx,
                    'Liveness should time out',
                    debug.livenessShouldTimeout,
                    (v) => debug.update((d) => d.livenessShouldTimeout = v),
                  ),
                  _switch(
                    ctx,
                    'Simulate camera permanently denied',
                    debug.simulateCameraDenied,
                    (v) => debug.update((d) => d.simulateCameraDenied = v),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  McfButton(
                    label: 'Apply & reload dashboard',
                    icon: Icons.refresh_outlined,
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      state.load();
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  McfButton(
                    label: 'Reset switches & flow statuses',
                    variant: McfButtonVariant.outlined,
                    icon: Icons.restore_outlined,
                    onPressed: () async {
                      debug.reset();
                      await state.resetFlowStatuses();
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      state.load();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

Widget _switch(
  BuildContext ctx,
  String title,
  bool value,
  ValueChanged<bool> onChanged,
) {
  return Semantics(
    label: '$title, ${value ? 'on' : 'off'}',
    child: SwitchListTile(
      title: Text(title, style: Theme.of(ctx).textTheme.bodyMedium),
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
    ),
  );
}
