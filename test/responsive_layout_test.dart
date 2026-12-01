import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Phone, small phone, tablet and desktop/web window sizes.
const sizes = {
  'phone': Size(402, 874),
  'small phone': Size(320, 568),
  'tablet': Size(820, 1180),
  'desktop': Size(1440, 900),
};

void main() {
  sizes.forEach((name, size) {
    testWidgets('$name: GTA 6 home, game picker and review screen fit', (
      tester,
    ) async {
      await pumpHome(tester, {
        'selectedGame': 'gta6',
        'selectedPlatform': 'playstation',
      }, size: size, firstOpenedAt: DateTime(2026, 12, 11));
      expect(tester.takeException(), isNull, reason: 'home');

      // All five games must be reachable in the picker.
      await openGameSheet(tester);
      expect(tester.takeException(), isNull, reason: 'game picker');
      await tester.scrollUntilVisible(
        find.text('Liberty City').last,
        50,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Liberty City'), findsWidgets);
      // The sheet can cover the whole small screen, so close it directly.
      Navigator.of(tester.element(find.text('Liberty City').last)).pop();
      await settle(tester);

      // Review screen from a locked category (chips scroll sideways).
      await tester.scrollUntilVisible(
        find.text('Weapons'),
        100,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
            )
            .first,
      );
      await tester.ensureVisible(find.text('Weapons'));
      await settle(tester);
      await tester.tap(find.text('Weapons'));
      await settle(tester);
      await tester.tap(find.text('Unlock for Free').first);
      await settle(tester);
      expect(find.text('Review to Unlock'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'review screen');

      await closeApp(tester);
    });
  });
}
