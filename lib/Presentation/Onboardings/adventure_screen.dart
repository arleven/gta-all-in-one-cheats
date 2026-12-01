import 'package:all_gta/Presentation/Onboardings/select_category.dart';
import 'package:flutter/material.dart';
import 'package:all_gta/Models/theme_colors.dart';
import 'package:all_gta/Presentation/Settings_Screen/webview_screen.dart';
import 'package:flutter/gestures.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChooseAdventureScreen extends StatefulWidget {
  const ChooseAdventureScreen({super.key});

  @override
  State<ChooseAdventureScreen> createState() => _ChooseAdventureScreenState();
}

class _ChooseAdventureScreenState extends State<ChooseAdventureScreen> {
  final String _imagePath = 'assets/images/invincible.png';
  final Set<int> _selectedIndexes = {};

  final List<Map<String, String>> _games = [
    {'title': 'San Andreas', 'desc': 'Classic streets, endless memories'},
    {'title': 'GTA V', 'desc': 'Unlimited fun, endless chaos'},
    {'title': 'Vice City', 'desc': 'Neon nights, 80s vibes forever'},
    {'title': 'Liberty City', 'desc': 'Concrete jungle, survive the grind'},
    {'title': 'GTA 6', 'desc': 'New state, new stories, new chaos'},
  ];

  void openWebView(BuildContext context, String url) {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => WebViewFullScreen(url: url),
        transitionsBuilder: (_, animation, __, child) {
          const begin = Offset(0.0, 1.0);
          const end = Offset.zero;
          const curve = Curves.easeInOut;

          final tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
  }

  //MARK: Build Methods

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF0E0E0E),
              const Color(0xFF0E0E0E),
              AppColors.bottomGradiant,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.0, 0.85, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 20),
                      const Text(
                        "Choose Your\n Game",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Swipe to pick your playstyle—we’ll handle the rest.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white70,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 32),

                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _games.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 16,
                              crossAxisSpacing: 16,
                              childAspectRatio: 1.0,
                            ),
                        itemBuilder: (context, index) {
                          final game = _games[index];
                          final isSelected = _selectedIndexes.contains(index);

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                if (isSelected) {
                                  _selectedIndexes.remove(index);
                                } else {
                                  _selectedIndexes.add(index);
                                }
                              });
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primaryButton
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Image.asset(
                                      _imagePath,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: double.infinity,
                                    ),
                                  ),
                                  Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.black.withOpacity(0.6),
                                          Colors.transparent,
                                        ],
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 16,
                                    left: 0,
                                    right: 0,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Text(
                                          game['title']!,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          game['desc']!,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.white70,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                      const SizedBox(height: 100),

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _selectedIndexes.isEmpty
                              ? null
                              : () async {
                                  if (_selectedIndexes.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please select at least one game to continue',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  final selectedGames = _selectedIndexes
                                      .map((index) {
                                        final gameTitle =
                                            _games[index]['title']!;
                                        switch (gameTitle) {
                                          case 'GTA V':
                                            return 'gtav';
                                          case 'San Andreas':
                                            return 'sanandreas';
                                          case 'Vice City':
                                            return 'vicecity';
                                          case 'Liberty City':
                                            return 'libertycity';
                                          case 'GTA 6':
                                            return 'gta6';
                                          default:
                                            return '';
                                        }
                                      })
                                      .where((key) => key.isNotEmpty)
                                      .toList();

                                  final prefs =
                                      await SharedPreferences.getInstance();
                                  await prefs.setStringList(
                                    'selectedGames',
                                    selectedGames,
                                  );

                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (ctx) => SelectCategory(),
                                    ),
                                  );
                                },

                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedIndexes.isEmpty
                                ? Colors.greenAccent.shade100
                                : AppColors.primaryButton,
                            foregroundColor: Colors.black,
                            disabledBackgroundColor:
                                Colors.greenAccent.shade100,
                            disabledForegroundColor: Colors.black45,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Continue',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 11,
                          ),
                          children: [
                            const TextSpan(
                              text:
                                  "We won't share this information with anyone. Go to GTA cheat codes's ",
                            ),
                            TextSpan(
                              text: "Terms of Use",
                              style: const TextStyle(
                                decoration: TextDecoration.underline,
                                color: Colors.white,
                              ),
                              recognizer: TapGestureRecognizer()
                                ..onTap = () {
                                  openWebView(
                                    context,
                                    'https://arleven.com/projects/Cheatpad/tnc',
                                  );
                                },
                            ),
                            const TextSpan(text: " and "),
                            TextSpan(
                              text: "Privacy Policy",
                              style: const TextStyle(
                                decoration: TextDecoration.underline,
                                color: Colors.white,
                              ),
                              recognizer: TapGestureRecognizer()
                                ..onTap = () {
                                  openWebView(
                                    context,
                                    'https://arleven.com/projects/Cheatpad/privacy',
                                  );
                                },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
