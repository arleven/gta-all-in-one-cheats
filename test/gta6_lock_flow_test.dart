import 'package:all_gta/Models/cheat_cards.dart';
import 'package:all_gta/Models/image_swiper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

final unlockButton = find.text('Unlock for Free');

/// Wide enough that every category chip is on screen.
const wide = Size(1000, 874);

/// Taps a category chip in the home screen's section bar.
Future<void> openSection(WidgetTester tester, String section) async {
  await tester.tap(find.text(section).first);
  await settle(tester);
}

void main() {
  testWidgets('GTA 6 is in the game picker and loads its cheats', (
    tester,
  ) async {
    await pumpHome(tester, {});

    await openGameSheet(tester);
    expect(find.text('GTA 6'), findsWidgets);
    await tester.tap(find.text('GTA 6').last);
    await settle(tester);

    expect(await storedValue('selectedGame'), 'gta6');
    await openSection(tester, 'Player');
    expect(find.text(r'$250,000'), findsOneWidget);
    expectCheatsRender();
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });

  testWidgets('picking GTA 6 on PC switches to PlayStation', (tester) async {
    await pumpHome(tester, {
      'selectedGame': 'gtav',
      'selectedPlatform': 'pc',
    }, initialPlatform: 'pc');
    expect(shownPlatform(), 'pc');

    await pickGame(tester, 'GTA 6');

    expect(shownPlatform(), 'playstation');
    expect(await storedValue('selectedPlatform'), 'playstation');
    expect(find.text('GTA 6 is available on PlayStation and Xbox'), findsOne);
    await closeApp(tester);
  });

  testWidgets('installed on 11 Dec: GTA 6 middle categories are locked', (
    tester,
  ) async {
    await pumpHome(tester, {
      'selectedGame': 'gta6',
      'selectedPlatform': 'playstation',
    }, size: wide, firstOpenedAt: DateTime(2026, 12, 11, 9));

    await openSection(tester, 'Weapons');
    expect(unlockButton, findsWidgets);
    expect(find.byType(CheatCard), findsNothing);

    await openSection(tester, 'Screen Filters');
    expect(unlockButton, findsWidgets);

    await openSection(tester, 'Player');
    expect(unlockButton, findsNothing);
    expectCheatsRender();
    await closeApp(tester);
  });

  testWidgets('installed on 11 Dec: other games lock Weapons and Vehicle', (
    tester,
  ) async {
    await pumpHome(tester, {
      'selectedGame': 'gtav',
      'selectedPlatform': 'playstation',
    }, size: wide, firstOpenedAt: DateTime(2026, 12, 11));

    await openSection(tester, 'Weapons');
    expect(unlockButton, findsWidgets);
    await closeApp(tester);
  });

  for (final installed in [DateTime(2026, 11, 30), DateTime(2026, 12, 10, 23, 59)]) {
    testWidgets('installed on ${installed.day} ${installed.month}: never locked', (
      tester,
    ) async {
      await pumpHome(tester, {
        'selectedGame': 'gta6',
        'selectedPlatform': 'xbox',
      }, initialPlatform: 'xbox', size: wide, firstOpenedAt: installed);

      for (final section in ['Weapons', 'Vehicle', 'Screen Filters']) {
        await openSection(tester, section);
        expect(unlockButton, findsNothing, reason: section);
        expectCheatsRender();
      }
      await closeApp(tester);
    });
  }

  testWidgets('review to unlock opens the review screen and unlocks', (
    tester,
  ) async {
    await pumpHome(tester, {
      'selectedGame': 'gta6',
      'selectedPlatform': 'playstation',
    }, size: wide, firstOpenedAt: DateTime(2026, 12, 11));

    await openSection(tester, 'Weapons');
    await tester.tap(unlockButton.first);
    await settle(tester);
    expect(find.text('Review to Unlock'), findsOneWidget);

    await tester.tap(find.text('Review to Unlock'));
    await settle(tester, rounds: 20);

    await openSection(tester, 'Weapons');
    expect(unlockButton, findsNothing);
    expectCheatsRender();
    await closeApp(tester);
  });

  testWidgets('tapping a cheat opens the button sheet without a video', (
    tester,
  ) async {
    await pumpHome(tester, {
      'selectedGame': 'gta6',
      'selectedPlatform': 'playstation',
    });

    await openSection(tester, 'Player');
    await tester.tap(find.text(r'$250,000'));
    await settle(tester);

    expect(find.byType(SlidingImageViewer), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });
}
