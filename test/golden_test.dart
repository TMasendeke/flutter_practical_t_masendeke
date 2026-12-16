import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mcf_ui/mcf_ui.dart';

/// Golden tests for McfStatusChip in light and dark themes.
/// Regenerate with: flutter test --update-goldens test/golden_test.dart
void main() {
  Widget subject(Brightness brightness) {
    return MaterialApp(
      theme: buildMcfTheme(brightness),
      home: Scaffold(
        body: Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                McfStatusChip(
                  label: 'Identity verified',
                  tone: McfChipTone.success,
                ),
                SizedBox(height: 16),
                McfStatusChip(label: 'Not eligible', tone: McfChipTone.warning),
                SizedBox(height: 16),
                McfAmountDisplay(amount: 2486.35, currencySymbol: r'$'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('status chip + amount — light golden', (tester) async {
    await tester.pumpWidget(subject(Brightness.light));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/status_components_light.png'),
    );
  });

  testWidgets('status chip + amount — dark golden', (tester) async {
    await tester.pumpWidget(subject(Brightness.dark));
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/status_components_dark.png'),
    );
  });
}
