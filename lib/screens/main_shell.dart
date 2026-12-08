import 'package:flutter/material.dart';
import '../core/nav.dart';
import '../core/theme.dart';
import '../widgets/nav_bar.dart';
import 'home_screen.dart';
import 'level_map_screen.dart';
import 'settings_screen.dart';
import 'style_screen.dart';

/// Root screen with the bottom navigation bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _items = [
    NavItemData(Icons.sports_esports_rounded, 'Play', AppColors.btnGreen),
    NavItemData(Icons.map_rounded, 'Levels', AppColors.btnBlue),
    NavItemData(Icons.palette_rounded, 'Style', AppColors.btnPink),
    NavItemData(Icons.tune_rounded, 'Settings', AppColors.btnPurple),
  ];

  @override
  void initState() {
    super.initState();
    shellTab.addListener(_onTab);
  }

  @override
  void dispose() {
    shellTab.removeListener(_onTab);
    super.dispose();
  }

  void _onTab() => setState(() {});

  Widget _page(int i) {
    switch (i) {
      case 1:
        return const LevelMapScreen();
      case 2:
        return const StyleScreen();
      case 3:
        return const SettingsScreen();
      default:
        return const HomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tab = shellTab.value;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.02), end: Offset.zero).animate(anim), child: child),
              ),
              child: KeyedSubtree(key: ValueKey<int>(tab), child: _page(tab)),
            ),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: GlowNavBar(index: tab, items: _items, onChanged: (i) => shellTab.value = i)),
        ],
      ),
    );
  }
}

/// Space the tabs leave at the bottom so content isn't hidden by the nav bar.
double navBarSpace(BuildContext context) => 92 + MediaQuery.paddingOf(context).bottom;
