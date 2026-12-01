import 'package:all_gta/Presentation/Cheat_Screens/rate_unlock.dart';
import 'package:flutter/material.dart';
import 'package:all_gta/Networking/cheat_codes_model.dart';
import 'package:all_gta/Networking/cheat_service.dart';
import 'package:all_gta/Models/cheat_cards.dart';
import 'package:all_gta/Models/game_config.dart';
import 'package:all_gta/Models/theme_colors.dart';
import 'package:all_gta/Utils/code_mapper.dart';
import 'package:all_gta/Models/image_swiper.dart';
import 'package:all_gta/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:all_gta/Provider/recent_cheat.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:all_gta/services/lock_service.dart';

class SearchScreen extends StatefulWidget {
  final String platform;
  const SearchScreen({super.key, required this.platform});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  List<CheatCode> _allCheats = [];
  List<CheatCode> _filteredCheats = [];
  bool _isLoading = true;
  String _searchQuery = '';
  Set<String> _favorites = {};
  static const String _prefsKeyPrefix = 'favoriteCheats_';
  Set<String> _lockedSections = {'Weapons', 'Vehicle'};

  @override
  void initState() {
    super.initState();
    _loadCheats();
    _loadFavorites();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.microtask(() async {
        await Provider.of<RecentCheatsProvider>(
          context,
          listen: false,
        ).setPlatform(widget.platform);
      });
    });
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefsKeyPrefix${widget.platform.toLowerCase()}';
    final savedList = prefs.getStringList(key) ?? [];
    setState(() {
      _favorites = savedList.toSet();
    });
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefsKeyPrefix${widget.platform.toLowerCase()}';
    await prefs.setStringList(key, _favorites.toList());
  }

  void _toggleFavorite(String title) async {
    setState(() {
      if (_favorites.contains(title)) {
        _favorites.remove(title);
      } else {
        _favorites.add(title);
      }
    });
    await _saveFavorites();
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.platform != widget.platform) {
      final recentProvider = Provider.of<RecentCheatsProvider>(
        context,
        listen: false,
      );
      recentProvider.setPlatform(widget.platform);
      recentProvider.loadRecentHiddenLocations();
      _loadCheats();
    }
  }

  Future<void> _loadCheats() async {
    setState(() => _isLoading = true);
    final game = CheatService.selectedGame;
    List<CheatCode> cheats = [];

    switch (widget.platform.toLowerCase()) {
      case 'xbox':
        cheats = await CheatService.fetchXboxCheats(useCacheFirst: true);
        break;
      case 'playstation':
        cheats = await CheatService.fetchPlaystationCheats(useCacheFirst: true);
        break;
      case 'iphone':
        cheats = await CheatService.fetchIphoneCheats(useCacheFirst: true);
        break;
      case 'pc':
        cheats = await CheatService.fetchPcCheats(useCacheFirst: true);
        break;
    }

    if (!mounted) return;
    setState(() {
      _allCheats = cheats;
      final sections = cheats.map((e) => e.section).toSet().toList()..sort();
      _lockedSections = lockedSectionsFor(game, sections);
      _filteredCheats = [];
      _isLoading = false;
    });
  }

  void _onSearchChanged(String query) {
    final lowerQuery = query.toLowerCase();
    setState(() {
      _searchQuery = query;
      if (query.isEmpty) {
        _filteredCheats = [];
      } else {
        _filteredCheats = _allCheats.where((cheat) {
          return cheat.title.toLowerCase().contains(lowerQuery) ||
              cheat.description.toLowerCase().contains(lowerQuery) ||
              cheat.codes.toLowerCase().contains(lowerQuery) ||
              cheat.section.toLowerCase().contains(lowerQuery);
        }).toList();
      }
    });
  }

  _showBottomSheetWithImages(CheatCode cheat) async {
    debugPrint('🧩 Opening bottom sheet for: ${cheat.title}');
    debugPrint('📝 Description: ${cheat.description}');
    debugPrint('💾 Code: ${cheat.codes}');
    final codes = cheat.codes.split(',').map((code) => code.trim()).toList();
    final imageMapper = widget.platform.toLowerCase() == 'playstation'
        ? getPlaystationImagePath
        : getXboxImagePath;
    final imagePaths = codes.map((code) => imageMapper(code)).toList();
    final codeTexts = codes;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.75,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SlidingImageViewer(
            imagePaths: imagePaths,
            codeTexts: codeTexts,
            desc: cheat.description,
            title: cheat.title,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RecentCheatsProvider>(
      builder: (context, recentProvider, child) {
        final recentCheats = recentProvider.recentCheats;

        return SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : GestureDetector(
                  onTap: () => FocusScope.of(context).unfocus(),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text(
                        'Search',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              onChanged: _onSearchChanged,
                              keyboardAppearance: Brightness.dark,
                              decoration: InputDecoration(
                                hintText: AppLocalizations.of(
                                  context,
                                )!.searchText,
                                hintStyle: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: Color.fromRGBO(200, 196, 196, 1),
                                ),
                                prefixIcon: const Icon(
                                  Icons.search,
                                  color: Color.fromRGBO(200, 196, 196, 1),
                                  size: 30,
                                ),
                                filled: true,
                                fillColor: AppColors.notSelectedbg,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 20,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: const BorderSide(
                                    color: Color.fromRGBO(255, 255, 255, 0.1),
                                    width: 2,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(25),
                                  borderSide: const BorderSide(
                                    color: Color.fromRGBO(255, 255, 255, 0.1),
                                    width: 2,
                                  ),
                                ),
                              ),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          if (_searchFocusNode.hasFocus ||
                              _searchQuery.isNotEmpty)
                            TextButton(
                              onPressed: () {
                                _searchController.clear();
                                _onSearchChanged('');
                                _searchFocusNode.unfocus();
                              },
                              child: Text(
                                'Cancel',
                                style: TextStyle(
                                  color: AppColors.primaryButton,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      if (_searchQuery.isEmpty)
                        recentCheats.isEmpty
                            ? SizedBox(
                                height:
                                    MediaQuery.of(context).size.height * 0.6,
                                child: const Center(
                                  child: Text(
                                    'Search any cheats here',
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: Colors.grey,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (recentCheats.isNotEmpty) ...[
                                    const Padding(
                                      padding: EdgeInsets.only(bottom: 12),
                                      child: Text(
                                        'Recent Cheat Codes',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    ...recentCheats.map((cheat) {
                                      bool useImages =
                                          widget.platform.toLowerCase() ==
                                              'playstation' ||
                                          widget.platform.toLowerCase() ==
                                              'xbox';
                                      String Function(String)? imageMapper;
                                      if (widget.platform.toLowerCase() ==
                                          'playstation') {
                                        imageMapper = getPlaystationImagePath;
                                      } else if (widget.platform
                                              .toLowerCase() ==
                                          'xbox') {
                                        imageMapper = getXboxImagePath;
                                      }

                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6,
                                        ),
                                        child: CheatCard(
                                          title: cheat.title,
                                          desc: cheat.description,
                                          phoneNum: cheat.phoneNum,
                                          buttons: cheat.codes
                                              .split(',')
                                              .map((b) => b.trim())
                                              .toList(),
                                          isFavorite: _favorites.contains(
                                            cheat.title,
                                          ),
                                          onFavoriteToggle: (_) =>
                                              _toggleFavorite(cheat.title),
                                          useImages: useImages,
                                          imageMapper: imageMapper,
                                          onTap: () {
                                            // PC and iPhone cheats have no button sheet.
                                            if (widget.platform != 'iphone' && widget.platform != 'pc') {
                                              _showBottomSheetWithImages(cheat);
                                            }
                                          },
                                        ),
                                      );
                                    }),
                                    const SizedBox(height: 30),
                                  ],

                                ],
                              )
                      else if (_filteredCheats.isEmpty)
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.6,
                          child: Center(
                            child: Text(
                              'No cheats found for "$_searchQuery"',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.grey,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_filteredCheats.isNotEmpty) ...[
                              const Padding(
                                padding: EdgeInsets.only(bottom: 8),
                                child: Text(
                                  'Cheat Codes',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              ..._filteredCheats.map((cheat) {
                                bool useImages =
                                    widget.platform.toLowerCase() ==
                                        'playstation' ||
                                    widget.platform.toLowerCase() == 'xbox';

                                String Function(String)? imageMapper;
                                if (widget.platform.toLowerCase() ==
                                    'playstation') {
                                  imageMapper = getPlaystationImagePath;
                                } else if (widget.platform.toLowerCase() ==
                                    'xbox') {
                                  imageMapper = getXboxImagePath;
                                }

                                final isLocked =
                                    LockService.instance.shouldShowLock(
                                      cheat.section,
                                      _lockedSections,
                                    );

                                if (isLocked) {
                                  return Card(
                                    color: AppColors.notSelectedbg,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                        horizontal: 12,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            cheat.title,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w500,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Align(
                                            alignment: Alignment.centerLeft,
                                            child: GestureDetector(
                                              onTap: () {
                                                Navigator.of(context).push(
                                                  MaterialPageRoute(
                                                    builder: (_) =>
                                                        const ReviewToUnlcock(),
                                                  ),
                                                );
                                              },
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                      vertical: 8,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: const Color.fromRGBO(
                                                    31,
                                                    69,
                                                    50,
                                                    1,
                                                  ),
                                                  border: Border.all(
                                                    width: 1.8,
                                                    color: const Color.fromRGBO(
                                                      31,
                                                      164,
                                                      106,
                                                      1,
                                                    ),
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  AppLocalizations.of(
                                                    context,
                                                  )!.unlock,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w500,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                } else {
                                  return CheatCard(
                                    title: cheat.title,
                                    desc: cheat.description,
                                    phoneNum: cheat.phoneNum,
                                    buttons: cheat.codes
                                        .split(',')
                                        .map((b) => b.trim())
                                        .toList(),
                                    isFavorite: _favorites.contains(
                                      cheat.title,
                                    ),
                                    onFavoriteToggle: (_) =>
                                        _toggleFavorite(cheat.title),
                                    useImages: useImages,
                                    imageMapper: imageMapper,
                                    onTap: () {
                                      // PC and iPhone cheats have no button sheet.
                                      if (widget.platform != 'iphone' && widget.platform != 'pc') {
                                        _showBottomSheetWithImages(cheat);
                                      }
                                    },
                                  );
                                }
                              }),
                              const SizedBox(height: 20),
                            ],

                          ],
                        ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
