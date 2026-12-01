import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:all_gta/Models/bottom_bar.dart';
import 'package:all_gta/Models/cheat_cards.dart';
import 'package:all_gta/Networking/cheat_service.dart';
import 'package:all_gta/Networking/hidden_location_service.dart';
import 'package:all_gta/Provider/game_provider.dart';
import 'package:all_gta/Provider/recent_cheat.dart';
import 'package:all_gta/l10n/app_localizations.dart';
import 'package:all_gta/services/lock_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const homeTitles = {
  'playstation': 'Playstation',
  'xbox': 'Xbox',
  'pc': 'PC',
  'iphone': 'iPhone',
};

const ttsChannel = MethodChannel('flutter_tts');

const pluginChannels = [
  'amplitude_flutter',
  'flutter_tts',
  'plugins.flutter.io/firebase_analytics',
  'plugins.flutter.io/firebase_crashlytics',
  'plugins.flutter.io/firebase_core',
  'af-api',
  'af-events',
  'purchases_flutter',
  'plugins.flutter.io/url_launcher',
];

/// Boots the real home (bottom bar + screens) with [prefs] as stored state.
Future<void> pumpHome(
  WidgetTester tester,
  Map<String, Object> prefs, {
  String initialGame = 'sanandreas',
  String initialPlatform = 'playstation',
  Size size = const Size(402, 874),
  DateTime? firstOpenedAt,
}) async {
  tester.binding.defaultBinaryMessenger.setMockMessageHandler(
    'dev.flutter.pigeon.firebase_analytics_platform_interface.'
    'FirebaseAnalyticsHostApi.getAppInstanceId',
    (_) async => const StandardMessageCodec().encodeMessage(<Object?>['test-app-instance']),
  );
  // Analytics plugins have no native side in widget tests.
  for (final channel in pluginChannels) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      MethodChannel(channel),
      (_) async => null,
    );
  }

  // Cached loads belong to the previous test's fake-async zone.
  rootBundle.clear();

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  if (firstOpenedAt != null) {
    // A brand-new install: LockService runs before anything else is saved.
    SharedPreferences.setMockInitialValues({});
    await LockService.instance.init(now: firstOpenedAt);
    final saved = await SharedPreferences.getInstance();
    SharedPreferences.setMockInitialValues({
      for (final key in saved.getKeys()) key: saved.get(key)!,
      'selectedGames': ['gtav', 'sanandreas', 'vicecity', 'libertycity'],
      ...prefs,
    });
  } else {
    SharedPreferences.setMockInitialValues({
      'unlockedReviewed': true,
      'selectedGames': ['gtav', 'sanandreas', 'vicecity', 'libertycity'],
      ...prefs,
    });
    // Existing data, so this user is never locked.
    await LockService.instance.init(now: DateTime(2026, 12, 20));
  }
  PackageInfo.setMockInitialValues(
    appName: 'all_gta',
    packageName: 'all_gta',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
  );
  CheatService.updateSelectedGame('sanandreas');
  HiddenLocationService.updateHiddenSelectedGame('sanandreas');

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => GameProvider()),
        ChangeNotifierProvider(create: (_) => RecentCheatsProvider()),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BottomBars(
          initialGame: initialGame,
          initialPlatform: initialPlatform,
        ),
      ),
    ),
  );
  await settle(tester);
}

/// Home rebuilds itself continuously, so pumpAndSettle never returns. Large
/// JSON assets are decoded in an isolate, hence runAsync.
Future<void> settle(WidgetTester tester, {int rounds = 12}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Unmounts everything so no timers outlive the test.
Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

Future<void> openGameSheet(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.videogame_asset));
  await settle(tester);
}

Future<void> pickGame(WidgetTester tester, String title) async {
  await openGameSheet(tester);
  await tester.tap(find.text(title).last);
  await settle(tester);
}

Future<void> openTab(WidgetTester tester, IconData icon) async {
  await tester.tap(
    find.descendant(
      of: find.byType(BottomNavigationBar),
      matching: find.byIcon(icon),
    ),
  );
  await settle(tester);
}

Future<void> openSettings(WidgetTester tester) =>
    openTab(tester, Icons.settings);

String shownPlatform() => homeTitles.entries
    .firstWhere((e) => find.text(e.value).evaluate().isNotEmpty)
    .key;

Future<String?> storedValue(String key) async =>
    (await SharedPreferences.getInstance()).getString(key);

void expectCheatsRender() {
  expect(find.byType(CheatCard), findsWidgets);
}
