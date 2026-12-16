import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mcf_ui/mcf_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_practical_t_masendeke/app.dart';
import 'package:flutter_practical_t_masendeke/core/debug_config.dart';
import 'package:flutter_practical_t_masendeke/data/banking_repository.dart';
import 'package:flutter_practical_t_masendeke/state/app_state.dart';

Future<AppState> _pumpDashboard(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final state = AppState(
    repository: FakeBankingRepository(activityCount: 1),
    prefs: prefs,
  );
  await tester.pumpWidget(WireMitApp(state: state, debug: DebugConfig()));
  unawaited(state.init());
  await tester.pumpAndSettle();
  return state;
}

Future<void> _openWalletFlow(WidgetTester tester) async {
  // Dashboard card tile → card details → wallet button (summary step).
  await tester.ensureVisible(find.text('View card'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('View card'));
  await tester.pumpAndSettle();
  expect(find.text('Card details'), findsWidgets);

  await tester.scrollUntilVisible(find.byType(McfWalletButton), 250);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('wallet-button')));
  await tester.pumpAndSettle();
  expect(find.textContaining('Add your card'), findsWidgets);

  // Summary → terms.
  await tester.scrollUntilVisible(find.byType(McfWalletButton), 250);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('wallet-button')));
  await tester.pumpAndSettle();
  expect(find.text('Terms & conditions'), findsOneWidget);

  // Accept terms → OTP.
  await tester.ensureVisible(find.byType(CheckboxListTile));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(CheckboxListTile));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Continue'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
  expect(find.text('Enter the verification code'), findsOneWidget);
}

void main() {
  testWidgets(
    'wallet flow: valid code (not 000000) adds card and updates state',
    (tester) async {
      final state = await _pumpDashboard(tester);
      await _openWalletFlow(tester);

      await tester.enterText(
        find.byKey(const ValueKey('code-input-field')),
        '123456',
      );
      await tester.pump();
      await tester.tap(find.text('Verify & add card'));
      await tester.pump();
      // Processing step lasts 1800ms (fake time). Pump in bounded steps
      // instead of pumpAndSettle (spinner + resend timer never "settle").
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 150));
        if (find.text('Card added').evaluate().isNotEmpty) break;
      }
      await tester.pump();

      expect(find.text('Card added'), findsOneWidget);
      expect(state.isInWallet, isTrue);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      // Dashboard reflects the wallet result.
      expect(find.text('In wallet'), findsWidgets);
    },
  );

  testWidgets('wallet flow: three wrong (000000) attempts fail the flow', (
    tester,
  ) async {
    final state = await _pumpDashboard(tester);
    await _openWalletFlow(tester);

    for (var attempt = 1; attempt <= 3; attempt++) {
      await tester.enterText(
        find.byKey(const ValueKey('code-input-field')),
        '000000',
      );
      await tester.pump();
      await tester.tap(find.text('Verify & add card'));
      await tester.pumpAndSettle();
      if (attempt < 3) {
        expect(find.textContaining('attempt(s) left'), findsOneWidget);
      }
    }

    expect(find.text('Couldn’t add your card'), findsOneWidget);
    expect(state.walletStatus, WalletStatus.failed);

    // Leave via back-out to cancel the resend timer cleanly.
    await tester.scrollUntilVisible(find.text('Back to card'), 250);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to card'));
    await tester.pumpAndSettle();
  });
}
