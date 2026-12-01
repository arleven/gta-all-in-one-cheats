class GameConfig {
  final String key;
  final String title;
  final List<String> supportedPlatforms;

  /// Shown when switching to this game forced a platform change.
  final String? platformMessage;

  /// Games added after onboarding shipped aren't in the 'selectedGames' list
  /// existing users saved, so they must not be rejected because of it.
  final bool skipOnboardingCheck;

  /// Locks every category between the first and the last one shown, instead of
  /// the default Weapons and Vehicle.
  final bool lockMiddleSections;

  const GameConfig({
    required this.key,
    required this.title,
    required this.supportedPlatforms,
    this.platformMessage,
    this.skipOnboardingCheck = false,
    this.lockMiddleSections = false,
  });
}

const String defaultGameKey = 'sanandreas';

const List<GameConfig> gameConfigs = [
  GameConfig(
    key: 'gta6',
    title: 'GTA 6',
    supportedPlatforms: ['playstation', 'xbox'],
    platformMessage: 'GTA 6 is available on PlayStation and Xbox',
    skipOnboardingCheck: true,
    lockMiddleSections: true,
  ),
  GameConfig(
    key: 'gtav',
    title: 'GTA V',
    supportedPlatforms: ['playstation', 'xbox', 'pc', 'iphone'],
  ),
  GameConfig(
    key: 'sanandreas',
    title: 'San Andreas',
    supportedPlatforms: ['playstation', 'xbox', 'pc', 'iphone'],
  ),
  GameConfig(
    key: 'vicecity',
    title: 'Vice City',
    supportedPlatforms: ['playstation', 'xbox', 'pc', 'iphone'],
  ),
  GameConfig(
    key: 'libertycity',
    title: 'Liberty City',
    supportedPlatforms: ['playstation'],
  ),
];

final List<String> allGameKeys = [for (final game in gameConfigs) game.key];

final Map<String, String> gameTitles = {
  for (final game in gameConfigs) game.key: game.title,
};

GameConfig gameConfigFor(String gameKey) {
  return gameConfigs.firstWhere(
    (game) => game.key == gameKey,
    orElse: () => gameConfigs.firstWhere((game) => game.key == defaultGameKey),
  );
}

bool isPlatformSupported(String gameKey, String platform) {
  return gameConfigFor(gameKey).supportedPlatforms.contains(platform);
}

/// Keeps [platform] when [gameKey] supports it, otherwise returns the first
/// platform the game supports.
String resolvePlatform(String gameKey, String platform) {
  final supported = gameConfigFor(gameKey).supportedPlatforms;
  return supported.contains(platform) ? platform : supported.first;
}

/// Categories behind the review prompt. [sections] is in display order.
Set<String> lockedSectionsFor(String gameKey, List<String> sections) {
  if (!gameConfigFor(gameKey).lockMiddleSections) {
    return {'Weapons', 'Vehicle'};
  }
  if (sections.length < 3) return {};
  return sections.sublist(1, sections.length - 1).toSet();
}

/// Games offered in the pickers: the ones chosen during onboarding, in the
/// same order, followed by games added later (see [GameConfig.skipOnboardingCheck])
/// so existing users can find them too.
List<String> allowedGamesFrom(List<String>? selectedGames) {
  final selected = [
    for (final key in selectedGames ?? const [defaultGameKey])
      if (allGameKeys.contains(key)) key,
  ];
  if (selected.isEmpty) selected.add(defaultGameKey);
  return [
    ...selected,
    for (final game in gameConfigs)
      if (game.skipOnboardingCheck && !selected.contains(game.key)) game.key,
  ];
}
