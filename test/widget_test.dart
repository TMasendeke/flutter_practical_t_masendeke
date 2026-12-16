import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_practical_t_masendeke/main.dart' as app;

void main() {
  testWidgets('app entry point launches the WireMit dashboard', (tester) async {
    SharedPreferences.setMockInitialValues({});
    app.main();
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    expect(find.text('WireMit'), findsOneWidget);
    expect(find.text('Flutter Demo Home Page'), findsNothing);
  });
}
