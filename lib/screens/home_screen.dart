import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../providers/app_state.dart';
import '../providers/game_provider.dart';
import '../services/level_generator.dart';
import '../widgets/animated_background.dart';
import '../widgets/chunky.dart';
import '../widgets/logo.dart';
import 'game_screen.dart';
import 'level_map_screen.dart';
import 'onboarding_screen.dart';
import 'settings_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = uiScale(context);
    final level = app.unlockedLevel > kMaxLevel ? kMaxLevel : app.unlockedLevel;
    final theme = WorldTheme.of(level);
    final txt = theme.dark ? Colors.white : AppColors.ink;

    return Scaffold(
      body: AnimatedBackground(
        top: theme.bg,
        bottom: theme.bg2,
        child: SafeArea(
          child: LayoutBuilder(builder: (context, c) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 26 * s, vertical: 12 * s),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 8 * s),
                                decoration: BoxDecoration(color: Colors.white.o(0.85), borderRadius: BorderRadius.circular(22)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.star_rounded, color: const Color(0xFFFFB300), size: 22 * s),
                                    SizedBox(width: 4 * s),
                                    Text('${app.totalStars}', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16 * s, color: AppColors.ink)),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              ChunkyButton(
                                width: 48 * s,
                                height: 44 * s,
                                radius: 14,
                                depth: 5,
                                color: AppColors.btnPurple,
                                onTap: () => showSettingsSheet(context),
                                child: Icon(Icons.settings_rounded, color: Colors.white, size: 24 * s),
                              ),
                            ],
                          ),
                          SizedBox(height: 18 * s),
                          Floating(child: PatchesLogo(size: 150 * s)),
                          SizedBox(height: 14 * s),
                          OutlinedText('PATCHES', size: 46 * s, fill: Colors.white, stroke: AppColors.ink, strokeWidth: 9, letterSpacing: 3, shadow: const Offset(0, 6)),
                          SizedBox(height: 10 * s),
                          Text('3D BLOCK PUZZLE', style: TextStyle(color: txt, fontWeight: FontWeight.w800, letterSpacing: 3, fontSize: 12 * s)),
                          SizedBox(height: 28 * s),
                          ChunkyButton(
                            width: double.infinity,
                            height: 66 * s,
                            radius: 22,
                            depth: 8,
                            color: AppColors.btnGreen,
                            onTap: () {
                              context.read<GameProvider>().loadLevel(level);
                              Navigator.of(context).push(fadeRoute(const GameScreen()));
                            },
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ButtonLabel('PLAY', icon: Icons.play_arrow_rounded, size: 24 * s),
                                Text('Level $level · ${LevelGenerator.difficulty(level)}', style: TextStyle(color: Colors.white.o(0.9), fontWeight: FontWeight.w700, fontSize: 12 * s)),
                              ],
                            ),
                          ),
                          SizedBox(height: 10 * s),
                          ChunkyButton(
                            width: double.infinity,
                            height: 56 * s,
                            color: AppColors.btnBlue,
                            onTap: () => Navigator.of(context).push(fadeRoute(const LevelMapScreen())),
                            child: ButtonLabel('LEVEL MAP', icon: Icons.map_rounded, size: 19 * s),
                          ),
                          SizedBox(height: 14 * s),
                          Row(
                            children: [
                              Expanded(
                                child: ChunkyButton(
                                  height: 48 * s,
                                  radius: 16,
                                  depth: 6,
                                  color: AppColors.btnOrange,
                                  onTap: () => Navigator.of(context).push(fadeRoute(const OnboardingScreen(replay: true))),
                                  child: ButtonLabel('How to play', icon: Icons.help_outline_rounded, size: 15 * s),
                                ),
                              ),
                              SizedBox(width: 10 * s),
                              ChunkyButton(
                                width: 56 * s,
                                height: 48 * s,
                                radius: 16,
                                depth: 6,
                                color: app.soundOn ? AppColors.btnPink : AppColors.btnGrey,
                                onTap: () => app.setSound(!app.soundOn),
                                child: Icon(app.soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: Colors.white, size: 24 * s),
                              ),
                              SizedBox(width: 10 * s),
                              ChunkyButton(
                                width: 56 * s,
                                height: 48 * s,
                                radius: 16,
                                depth: 6,
                                color: app.musicOn ? AppColors.btnPurple : AppColors.btnGrey,
                                onTap: () => app.setMusic(!app.musicOn),
                                child: Icon(app.musicOn ? Icons.music_note_rounded : Icons.music_off_rounded, color: Colors.white, size: 24 * s),
                              ),
                            ],
                          ),
                          SizedBox(height: 20 * s),
                          Text('$kMaxLevel levels  •  ${app.completedCount} completed', style: TextStyle(color: txt.o(0.75), fontSize: 12 * s, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
