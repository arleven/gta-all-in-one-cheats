import 'package:all_gta/Models/game_config.dart';
import 'package:all_gta/services/lock_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Locked categories in GTA 6 (sorted, first and last stay free).
const gta6Sections = ['Player', 'Screen Filters', 'Vehicle', 'Weapons', 'World'];

Future<SharedPreferences> prefsWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

/// Fresh install (no saved keys) first opened at [now].
Future<LockService> freshInstall(DateTime now) async {
  final prefs = await prefsWith({});
  final service = LockService.instance;
  await service.init(prefs: prefs, now: now);
  return service;
}

/// Same device opened again later, keeping everything saved so far.
Future<LockService> reopen(DateTime now) async {
  final prefs = await SharedPreferences.getInstance();
  final service = LockService.instance;
  await service.init(prefs: prefs, now: now);
  return service;
}

void main() {
  final gta6Locked = lockedSectionsFor('gta6', gta6Sections);
  final gtavLocked = lockedSectionsFor('gtav', ['Player', 'Vehicle', 'Weapons']);

  test('GTA 6 locks the same categories as the reference app', () {
    expect(gta6Locked, {'Screen Filters', 'Vehicle', 'Weapons'});
    expect(gtavLocked, {'Weapons', 'Vehicle'});
  });

  test('cutoff constant is 11 Dec 2026', () {
    expect(LockService.lockStartDate, DateTime(2026, 12, 11));
  });

  group('first install date', () {
    final cases = <(String, DateTime, bool)>[
      ('30 Nov 2026 (start of free window)', DateTime(2026, 11, 30, 9), false),
      ('10 Dec 2026 00:00', DateTime(2026, 12, 10), false),
      ('10 Dec 2026 23:59:59 (last free moment)',
          DateTime(2026, 12, 10, 23, 59, 59, 999), false),
      ('11 Dec 2026 00:00 (first locked moment)', DateTime(2026, 12, 11), true),
      ('11 Dec 2026 18:00', DateTime(2026, 12, 11, 18), true),
      ('months later', DateTime(2027, 3, 1), true),
    ];

    for (final (name, installedAt, locked) in cases) {
      test('$name -> ${locked ? 'locked' : 'never locked'}', () async {
        final service = await freshInstall(installedAt);

        expect(service.isGrandfathered, !locked);
        expect(service.shouldShowLock('Weapons', gta6Locked), locked);
        expect(service.shouldShowLock('Screen Filters', gta6Locked), locked);
        expect(service.shouldShowLock('Weapons', gtavLocked), locked);
        // Categories that are never locked.
        expect(service.shouldShowLock('Player', gta6Locked), isFalse);
        expect(service.shouldShowLock('World', gta6Locked), isFalse);
      });
    }
  });

  test('install on 30 Nov stays unlocked forever, after 10 Dec and restarts',
      () async {
    await freshInstall(DateTime(2026, 11, 30));

    for (final later in [
      DateTime(2026, 12, 11),
      DateTime(2027, 1, 15),
      DateTime(2030, 6, 1),
    ]) {
      final service = await reopen(later);
      expect(service.isGrandfathered, isTrue);
      expect(service.shouldShowLock('Weapons', gta6Locked), isFalse);
    }
  });

  test('install on 10 Dec stays unlocked forever', () async {
    await freshInstall(DateTime(2026, 12, 10, 23, 59));
    final service = await reopen(DateTime(2027, 2, 1));
    expect(service.shouldShowLock('Vehicle', gta6Locked), isFalse);
  });

  test('saved first install date is never overwritten', () async {
    await freshInstall(DateTime(2026, 12, 1, 10));
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(LockService.firstInstallDateKey);

    await reopen(DateTime(2026, 12, 20));
    expect(prefs.getString(LockService.firstInstallDateKey), saved);
    expect(DateTime.parse(saved!), DateTime(2026, 12, 1, 10));
  });

  test('grandfathered flag never flips back to false', () async {
    final prefs = await prefsWith({
      LockService.firstInstallDateKey: '2027-01-01T00:00:00.000',
      LockService.grandfatheredKey: true,
    });
    await LockService.instance.init(prefs: prefs, now: DateTime(2027, 5, 1));

    expect(LockService.instance.isGrandfathered, isTrue);
    expect(prefs.getBool(LockService.grandfatheredKey), isTrue);
  });

  test('install on 11 Dec, review once -> unlocked permanently', () async {
    var service = await freshInstall(DateTime(2026, 12, 11, 8));
    expect(service.shouldShowLock('Weapons', gta6Locked), isTrue);

    await service.markUnlockedByReview();
    expect(service.shouldShowLock('Weapons', gta6Locked), isFalse);

    service = await reopen(DateTime(2027, 4, 1));
    expect(service.isGrandfathered, isFalse);
    expect(service.hasUnlockedByReview, isTrue);
    expect(service.shouldShowLock('Weapons', gta6Locked), isFalse);
  });

  group('existing users updating after 11 Dec are never locked', () {
    final existingData = <String, Map<String, Object>>{
      'favorites': {
        'favoriteCheats': ['Invincibility'],
      },
      'selected game': {'selectedGame': 'gtav'},
      'old free-window install date': {'installDate': '2026-03-01T00:00:00.000'},
      'onboarding done': {
        'selectedGames': ['gtav'],
      },
    };

    existingData.forEach((name, values) {
      test(name, () async {
        final prefs = await prefsWith(values);
        await LockService.instance.init(
          prefs: prefs,
          now: DateTime(2026, 12, 20),
        );

        expect(LockService.instance.isGrandfathered, isTrue);
        expect(
          LockService.instance.shouldShowLock('Weapons', gta6Locked),
          isFalse,
        );
        expect(prefs.getBool(LockService.grandfatheredKey), isTrue);
      });
    });
  });

  test('users who reviewed in an older version stay unlocked', () async {
    final prefs = await prefsWith({
      LockService.firstInstallDateKey: '2026-12-15T00:00:00.000',
      LockService.grandfatheredKey: false,
      LockService.legacyReviewUnlockKey: true,
    });
    await LockService.instance.init(prefs: prefs, now: DateTime(2026, 12, 16));

    expect(LockService.instance.shouldShowLock('Weapons', gta6Locked), isFalse);
    expect(prefs.getBool(LockService.reviewUnlockKey), isTrue);
  });

  group('debug date override', () {
    test('simulates a fresh install on the given date', () async {
      // A device that already has app data.
      final prefs = await prefsWith({'selectedGame': 'gta6'});
      await LockService.instance.init(
        prefs: prefs,
        now: DateTime(2026, 11, 30),
        debugOverride: LockDebugOverride(installDate: DateTime(2026, 12, 11)),
      );

      expect(LockService.instance.isGrandfathered, isFalse);
      expect(
        LockService.instance.shouldShowLock('Weapons', gta6Locked),
        isTrue,
      );
    });

    test('keeps a review unlock across restarts with the same override',
        () async {
      final override = LockDebugOverride(installDate: DateTime(2026, 12, 11));
      final prefs = await prefsWith({});
      await LockService.instance.init(prefs: prefs, debugOverride: override);
      await LockService.instance.markUnlockedByReview();

      await LockService.instance.init(prefs: prefs, debugOverride: override);
      expect(LockService.instance.hasUnlockedByReview, isTrue);
      expect(
        LockService.instance.shouldShowLock('Weapons', gta6Locked),
        isFalse,
      );
    });

    test('a different override starts over as a new install', () async {
      final prefs = await prefsWith({});
      await LockService.instance.init(
        prefs: prefs,
        debugOverride: LockDebugOverride(installDate: DateTime(2026, 12, 10)),
      );
      expect(LockService.instance.isGrandfathered, isTrue);

      await LockService.instance.init(
        prefs: prefs,
        debugOverride: LockDebugOverride(installDate: DateTime(2026, 12, 11)),
      );
      expect(LockService.instance.isGrandfathered, isFalse);
    });

    test('existing-user override is never locked', () async {
      final prefs = await prefsWith({});
      await LockService.instance.init(
        prefs: prefs,
        debugOverride: LockDebugOverride(
          installDate: DateTime(2026, 12, 20),
          existingUser: true,
        ),
      );
      expect(LockService.instance.isGrandfathered, isTrue);
    });
  });
}
