import 'package:all_gta/Models/game_config.dart';
import 'package:all_gta/Models/theme_colors.dart';
import 'package:all_gta/Networking/cheat_service.dart';
import 'package:all_gta/Networking/hidden_location_service.dart';
import 'package:all_gta/Presentation/Cheat_Screens/favorites.dart';
import 'package:all_gta/Presentation/Cheat_Screens/iphone.dart';
import 'package:all_gta/Presentation/Cheat_Screens/pc.dart';
import 'package:all_gta/Presentation/Cheat_Screens/playstation.dart';
import 'package:all_gta/Presentation/Cheat_Screens/search.dart';
import 'package:all_gta/Presentation/Cheat_Screens/xbox.dart';
import 'package:all_gta/Provider/recent_cheat.dart';
import 'package:all_gta/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:all_gta/Presentation/Settings_Screen/settings.dart';
import 'package:provider/provider.dart';
import 'package:all_gta/Provider/game_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BottomBars extends StatefulWidget {
  final String initialGame;
  final String initialPlatform;

  const BottomBars({
    super.key,
    required this.initialGame,
    required this.initialPlatform,
  });

  @override
  State<BottomBars> createState() => _BottomBarsState();
}

class _BottomBarsState extends State<BottomBars> {
  int _selectedIndex = 0;
  String? _selectedPlatformKey;
  List<String> _allowedGames = [];
  bool _initDone = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkPlatformChange();
    _watchForPlatformChange();
  }

Future<void> changeGame(String newGame) async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    final gameProvider = context.read<GameProvider>();
    final recentProvider = context.read<RecentCheatsProvider>();
    final oldPlatform = _selectedPlatformKey ?? widget.initialPlatform;
    final newPlatform = resolvePlatform(newGame, oldPlatform);

    // Everything up to setState runs synchronously (setString fills the prefs
    // cache right away), so no frame can pair the new game with a platform it
    // doesn't support.
    final saved = [
      prefs.setString('selectedGame', newGame),
      prefs.setString('selectedPlatform', newPlatform),
      gameProvider.setGame(newGame),
    ];
    HiddenLocationService.updateHiddenSelectedGame(newGame);
    setState(() => _selectedPlatformKey = newPlatform);

    final message = gameConfigFor(newGame).platformMessage;
    if (newPlatform != oldPlatform && message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: const Color.fromRGBO(0, 169, 115, 1),
            duration: const Duration(seconds: 2),
            // Floats above the bottom bar so the tabs stay tappable.
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(
              16,
              0,
              16,
              kBottomNavigationBarHeight + 16,
            ),
          ),
        );
    }

    await Future.wait(saved);
    await recentProvider.setGameAndPlatform(newGame, newPlatform);
  }

  String? _savedPlatform(SharedPreferences prefs) {
    final platform = prefs.getString('selectedPlatform');
    if (platform == null) return null;
    return resolvePlatform(
      prefs.getString('selectedGame') ?? widget.initialGame,
      platform,
    );
  }

  Future<void> _checkPlatformChange() async {
    final prefs = await SharedPreferences.getInstance();
    // _bootstrap picks the first platform.
    if (!mounted || !_initDone) return;
    final currentPlatform = _savedPlatform(prefs);

    if (currentPlatform != null && currentPlatform != _selectedPlatformKey) {
      setState(() {
        _selectedPlatformKey = currentPlatform;
      });

      final recentProvider = context.read<RecentCheatsProvider>();
      await recentProvider.setPlatform(currentPlatform);

      debugPrint(
        'Platform auto-refreshed in BottomBars: $_selectedPlatformKey',
      );
    }
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();

    _allowedGames = allowedGamesFrom(prefs.getStringList('selectedGames'));

    final storedPlatform =
        prefs.getString('selectedPlatform') ?? widget.initialPlatform;

    if (!mounted) return;
    final gameProvider = context.read<GameProvider>();
    await gameProvider.loadGame();

    var currentGame = gameProvider.selectedGame.isNotEmpty
        ? gameProvider.selectedGame
        : widget.initialGame;

    if (!_allowedGames.contains(currentGame)) {
      currentGame = _allowedGames.first;
      await gameProvider.setGame(currentGame);
    }

    CheatService.updateSelectedGame(currentGame);
    HiddenLocationService.updateHiddenSelectedGame(currentGame);

    // Corrects stored state like GTA 6 + PC before the first screen is built.
    final platform = resolvePlatform(currentGame, storedPlatform);
    if (platform != storedPlatform) {
      await prefs.setString('selectedPlatform', platform);
    }

    if (!mounted) return;
    final recentProvider = context.read<RecentCheatsProvider>();
    await recentProvider.setGameAndPlatform(currentGame, platform);

    if (!mounted) return;
    setState(() {
      _selectedPlatformKey = platform;
      _initDone = true;
    });
  }

  Future<void> _watchForPlatformChange() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || !_initDone) return;
    final platform = _savedPlatform(prefs);

    if (platform != null && platform != _selectedPlatformKey) {
      setState(() {
        _selectedPlatformKey = platform;
      });

      final recentProvider = context.read<RecentCheatsProvider>();
      await recentProvider.setPlatform(platform);

      debugPrint('🌀 Platform auto-refreshed in BottomBars → $platform');
    }
  }

  Widget _getPlatformScreen() {
    switch (_selectedPlatformKey) {
      case 'playstation':
        return Playstation(
          initialGame: widget.initialGame,
          initialPlatform: _selectedPlatformKey!,
          onGameChanged: changeGame,
        );
      case 'pc':
        return Pc(
          initialGame: widget.initialGame,
          initialPlatform: _selectedPlatformKey!,
          onGameChanged: changeGame,
        );
      case 'iphone':
        return Iphone(
          initialGame: widget.initialGame,
          initialPlatform: _selectedPlatformKey!,
          onGameChanged: changeGame,
        );
      case 'xbox':
      default:
        return XboxScreen(
          initialGame: widget.initialGame,
          initialPlatform: _selectedPlatformKey!,
          onGameChanged: changeGame,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initDone) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final screens = [
      KeyedSubtree(
        key: ValueKey('home_$_selectedPlatformKey'),
        child: _getPlatformScreen(),
      ),

      KeyedSubtree(
        key: ValueKey('search_$_selectedPlatformKey'),
        child: SearchScreen(
          platform: _selectedPlatformKey ?? widget.initialPlatform,
        ),
      ),
      const Favorites(),
      SettingsScreen(
        onPlatformChanged: (newPlatform) async {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('selectedPlatform', newPlatform);
          if (!mounted) return;

          setState(() => _selectedPlatformKey = newPlatform);

          final recentProvider = context.read<RecentCheatsProvider>();
          await recentProvider.setPlatform(newPlatform);
        },
        onGameChanged: changeGame,
      ),
    ];

    return Scaffold(
      backgroundColor: Color.fromRGBO(0, 0, 0, 1),

      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.bottomGradiant,
              Colors.black,
              Colors.black,
              Colors.black,
              Colors.black,
              Colors.black,
              Colors.black,
              Colors.black,
              Colors.black,
            ],
          ),
        ),
        child: Stack(
          children: [
            screens[_selectedIndex],
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: BottomNavigationBar(
                currentIndex: _selectedIndex,
                onTap: (index) => setState(() => _selectedIndex = index),
                backgroundColor: Colors.black,
                selectedItemColor: Colors.greenAccent,
                unselectedItemColor: Colors.white54,
                type: BottomNavigationBarType.fixed,
                iconSize: 22,
                selectedFontSize: 11,
                unselectedFontSize: 10,
                items: [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.home),
                    label: AppLocalizations.of(context)!.home,
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.search),
                    label: 'Search',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.favorite),
                    label: AppLocalizations.of(context)!.favoritesTitle,
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.settings),
                    label: AppLocalizations.of(context)!.settings,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
