import 'package:all_gta/Models/cheat_cards.dart';
import 'package:all_gta/Models/game_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  group('allowedGamesFrom', () {
    test('keeps onboarding picks in order and adds GTA 6 last', () {
      expect(allowedGamesFrom(['vicecity', 'gtav']), [
        'vicecity',
        'gtav',
        'gta6',
      ]);
    });

    test('GTA 6 picked during onboarding is not repeated', () {
      expect(allowedGamesFrom(['gta6', 'gtav']), ['gta6', 'gtav']);
    });

    test('no onboarding data falls back to San Andreas', () {
      expect(allowedGamesFrom(null), ['sanandreas', 'gta6']);
    });
  });

  testWidgets('hidden locations are no longer listed', (tester) async {
    // Liberty City is the game with hidden-location data on PlayStation.
    await pumpHome(tester, {
      'selectedGame': 'libertycity',
      'selectedPlatform': 'playstation',
    }, size: const Size(1000, 874));

    expectCheatsRender();
    expect(find.text('Hidden Locations'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('tapping a PC cheat opens no bottom sheet', (tester) async {
    await pumpHome(tester, {
      'selectedGame': 'gtav',
      'selectedPlatform': 'pc',
    }, initialPlatform: 'pc');

    await tester.tap(find.byType(CheatCard).first);
    await settle(tester);

    expect(find.byType(BottomSheet), findsNothing);
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });
}
