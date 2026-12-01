import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Decides whether "review to unlock" categories are locked for this user.
///
/// Users who first opened the app before [lockStartDate], and users who
/// already had the app before this feature shipped, are grandfathered and
/// never see locked cheats. Everyone else sees the locked categories until
/// they go through the review flow.
class LockService {
  LockService._();

  static final LockService instance = LockService._();

  /// First day (local device date) on which new installs see locked cheats.
  /// Installs on any earlier day are never locked. Change only this value to
  /// move the cutoff.
  static final DateTime lockStartDate = DateTime(2026, 12, 11);

  static const String firstInstallDateKey = 'first_install_date';
  static const String grandfatheredKey = 'is_grandfathered_user';

  /// Saved by the review screen. Same key as earlier app versions so users
  /// who already reviewed stay unlocked.
  static const String reviewUnlockKey = 'unlockedReviewed';

  /// Review flag written by older app versions.
  static const String legacyReviewUnlockKey = 'userClickedRate';

  static const String _debugAppliedOverrideKey = 'debug_lock_override_applied';

  bool _isGrandfathered = false;
  bool _hasUnlocked = false;
  DateTime? _firstInstallDate;

  bool get isGrandfathered => _isGrandfathered;
  bool get hasUnlockedByReview => _hasUnlocked;
  DateTime? get firstInstallDate => _firstInstallDate;

  /// Whether locked categories are shown as locked at all for this user.
  bool get locksActive => !_isGrandfathered && !_hasUnlocked;

  /// True when a cheat in [section] must show the "Unlock for Free" card.
  /// [lockedSections] comes from `lockedSectionsFor` in game_config.dart.
  bool shouldShowLock(String section, Set<String> lockedSections) {
    return locksActive && lockedSections.contains(section);
  }

  /// Loads or creates the lock state. Call once in `main()` before anything
  /// else writes to SharedPreferences, so a fresh install has no saved keys.
  ///
  /// [prefs], [now] and [debugOverride] exist for tests.
  Future<void> init({
    SharedPreferences? prefs,
    DateTime? now,
    LockDebugOverride? debugOverride,
  }) async {
    prefs ??= await SharedPreferences.getInstance();
    var today = now ?? DateTime.now();

    final override = debugOverride ?? LockDebugOverride.fromEnvironment();
    final useOverride = kDebugMode && override.isActive;
    if (useOverride) {
      today = await _applyDebugOverride(prefs, override) ?? today;
    }

    final savedDate = prefs.getString(firstInstallDateKey);
    final savedGrandfathered = prefs.getBool(grandfatheredKey);

    if (savedDate == null) {
      // Any existing key means the app was installed before this version.
      // A debug override decides this itself, since a test device has data.
      final isExistingUser = useOverride
          ? override.existingUser
          : prefs.getKeys().isNotEmpty;
      _firstInstallDate = today;
      _isGrandfathered = isExistingUser || isBeforeLockStart(today);
      await prefs.setString(firstInstallDateKey, today.toIso8601String());
      await prefs.setBool(grandfatheredKey, _isGrandfathered);
    } else {
      _firstInstallDate = DateTime.tryParse(savedDate);
      if (savedGrandfathered == true) {
        _isGrandfathered = true;
      } else if (savedGrandfathered == false) {
        _isGrandfathered = false;
      } else {
        // The date was saved but the flag wasn't, so work it out once.
        _isGrandfathered =
            _firstInstallDate == null || isBeforeLockStart(_firstInstallDate!);
        await prefs.setBool(grandfatheredKey, _isGrandfathered);
      }
    }

    _hasUnlocked =
        (prefs.getBool(reviewUnlockKey) ?? false) ||
        (prefs.getBool(legacyReviewUnlockKey) ?? false);
    if (_hasUnlocked && prefs.getBool(reviewUnlockKey) != true) {
      await prefs.setBool(reviewUnlockKey, true);
    }
  }

  /// Called when the user taps "Review to Unlock". The unlock is permanent.
  Future<void> markUnlockedByReview({SharedPreferences? prefs}) async {
    prefs ??= await SharedPreferences.getInstance();
    _hasUnlocked = true;
    await prefs.setBool(reviewUnlockKey, true);
  }

  /// Compares calendar dates only, so the time of day never matters.
  static bool isBeforeLockStart(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(
      lockStartDate.year,
      lockStartDate.month,
      lockStartDate.day,
    );
    return day.isBefore(start);
  }

  /// Simulates a fresh install on the override date. The saved lock state is
  /// reset only when the override changes, so restarts keep a review unlock.
  Future<DateTime?> _applyDebugOverride(
    SharedPreferences prefs,
    LockDebugOverride override,
  ) async {
    final signature = override.signature;
    if (prefs.getString(_debugAppliedOverrideKey) != signature) {
      await prefs.remove(firstInstallDateKey);
      await prefs.remove(grandfatheredKey);
      await prefs.remove(reviewUnlockKey);
      await prefs.remove(legacyReviewUnlockKey);
      await prefs.setString(_debugAppliedOverrideKey, signature);
    }
    debugPrint('[LockService] Debug override active: $signature');
    return override.installDate;
  }
}

/// Debug-only test hook, ignored in release builds. Pass with --dart-define:
///
///   LOCK_DEBUG_INSTALL_DATE=2026-12-11  pretend the app was installed that day
///   LOCK_DEBUG_EXISTING_USER=true       pretend an older version was installed
class LockDebugOverride {
  final DateTime? installDate;
  final bool existingUser;

  const LockDebugOverride({this.installDate, this.existingUser = false});

  factory LockDebugOverride.fromEnvironment() {
    const date = String.fromEnvironment('LOCK_DEBUG_INSTALL_DATE');
    const existing = bool.fromEnvironment('LOCK_DEBUG_EXISTING_USER');
    final parsed = date.isEmpty ? null : DateTime.tryParse(date);
    return LockDebugOverride(
      installDate: parsed == null
          ? null
          : DateTime(parsed.year, parsed.month, parsed.day, 12),
      existingUser: existing,
    );
  }

  bool get isActive => installDate != null || existingUser;

  String get signature =>
      '${installDate?.toIso8601String() ?? 'today'}|existing=$existingUser';
}
