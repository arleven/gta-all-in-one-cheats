import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  testWidgets('App home smoke test', (WidgetTester tester) async {
    await pumpHome(tester, {});

    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(shownPlatform(), 'playstation');
    expectCheatsRender();
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });
}
