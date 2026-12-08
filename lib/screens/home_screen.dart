import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/nav.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../providers/app_state.dart';
import '../providers/game_provider.dart';
import '../services/level_generator.dart';
import '../widgets/animated_background.dart';
import '../widgets/chunky.dart';
import '../widgets/glass.dart';
import '../widgets/logo.dart';
import 'game_screen.dart';
import 'main_shell.dart';
import 'onboarding_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _play(BuildContext context, int level) {
    context.read<GameProvider>().loadLevel(level);
    Navigator.of(context).push(fadeRoute(const GameScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = uiScale(context);
    final level = app.unlockedLevel > kMaxLevel ? kMaxLevel : app.unlockedLevel;
    final theme = WorldTheme.of(level);
    final daily = app.dailyLevel;

    return AnimatedBackground(
      top: SpaceColors.spaceTop,
      bottom: SpaceColors.spaceBottom(theme),
      accent: theme.dark ? const Color(0xFF4DE1FF) : theme.accent.lighten(0.2),
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(builder: (context, c) {
          return SingleChildScrollView(
            padding: EdgeInsets.only(bottom: navBarSpace(context)),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight - navBarSpace(context) > 0 ? c.maxHeight - navBarSpace(context) : 0),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 22 * s, vertical: 10 * s),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            _Chip(icon: Icons.star_rounded, color: const Color(0xFFFFC145), text: '${app.totalStars}', s: s),
                            SizedBox(width: 8 * s),
                            _Chip(icon: Icons.local_fire_department_rounded, color: AppColors.btnOrange, text: '${app.activeStreak}', s: s),
                            const Spacer(),
                            _RoundBtn(
                              icon: app.soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                              color: app.soundOn ? AppColors.btnPink : AppColors.btnGrey,
                              onTap: () => app.setSound(!app.soundOn),
                              s: s,
                            ),
                            SizedBox(width: 8 * s),
                            _RoundBtn(
                              icon: Icons.help_outline_rounded,
                              color: AppColors.btnBlue,
                              onTap: () => Navigator.of(context).push(fadeRoute(const OnboardingScreen(replay: true))),
                              s: s,
                            ),
                          ],
                        ),
                        SizedBox(height: 10 * s),
                        Floating(child: PatchesLogo(size: 128 * s)),
                        SizedBox(height: 10 * s),
                        GlowText('PATCHES', size: 44 * s, color: const Color(0xFF4DE1FF), letterSpacing: 6),
                        SizedBox(height: 4 * s),
                        Text('3D BLOCK PUZZLE', style: TextStyle(color: Colors.white.o(0.7), fontWeight: FontWeight.w700, letterSpacing: 4, fontSize: 11 * s)),
                        SizedBox(height: 22 * s),
                        ChunkyButton(
                          width: double.infinity,
                          height: 68 * s,
                          radius: 24,
                          depth: 8,
                          color: AppColors.btnGreen,
                          onTap: () => _play(context, level),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ButtonLabel('PLAY  •  LEVEL $level', icon: Icons.play_arrow_rounded, size: 21 * s),
                              Text('${LevelGenerator.difficulty(level)} · World ${WorldTheme.worldNumber(level)} · ${theme.name}', style: TextStyle(color: Colors.white.o(0.92), fontWeight: FontWeight.w700, fontSize: 11.5 * s)),
                            ],
                          ),
                        ),
                        SizedBox(height: 14 * s),
                        GlassCard(
                          glow: app.dailyDone ? AppColors.btnGreen : AppColors.btnOrange,
                          padding: EdgeInsets.all(14 * s),
                          child: Row(
                            children: [
                              Container(
                                width: 46 * s,
                                height: 46 * s,
                                decoration: BoxDecoration(shape: BoxShape.circle, color: (app.dailyDone ? AppColors.btnGreen : AppColors.btnOrange).o(0.2)),
                                child: Icon(app.dailyDone ? Icons.check_circle_rounded : Icons.bolt_rounded, color: app.dailyDone ? AppColors.btnGreen : AppColors.btnOrange, size: 28 * s),
                              ),
                              SizedBox(width: 12 * s),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Daily Challenge', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16 * s)),
                                    Text(app.dailyDone ? 'Done! Streak ${app.activeStreak} 🔥' : 'Level $daily · keep your streak', style: TextStyle(color: Colors.white.o(0.7), fontWeight: FontWeight.w600, fontSize: 12.5 * s)),
                                  ],
                                ),
                              ),
                              ChunkyButton(
                                width: 74 * s,
                                height: 40 * s,
                                radius: 14,
                                depth: 5,
                                color: AppColors.btnOrange,
                                onTap: () => _play(context, daily),
                                child: Text(app.dailyDone ? 'REPLAY' : 'GO', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13 * s)),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 12 * s),
                        Row(
                          children: [
                            Expanded(child: _Stat(label: 'Completed', value: '${app.completedCount}', color: AppColors.btnBlue, s: s)),
                            SizedBox(width: 10 * s),
                            Expanded(child: _Stat(label: 'Stars', value: '${app.totalStars}/${kMaxLevel * 3}', color: const Color(0xFFFFC145), s: s)),
                            SizedBox(width: 10 * s),
                            Expanded(child: _Stat(label: 'World', value: '${WorldTheme.worldNumber(level)}/${WorldTheme.worldNumber(kMaxLevel)}', color: AppColors.btnPink, s: s)),
                          ],
                        ),
                        SizedBox(height: 4 * s),
                        TextButton(
                          onPressed: () => shellTab.value = 1,
                          child: Text('Open level map  →', style: TextStyle(color: Colors.white.o(0.8), fontWeight: FontWeight.w700, fontSize: 13 * s)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final double s;
  const _Chip({required this.icon, required this.color, required this.text, required this.s});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 20,
      padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 7 * s),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20 * s),
          SizedBox(width: 4 * s),
          Text(text, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15 * s)),
        ],
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final double s;
  const _RoundBtn({required this.icon, required this.color, required this.onTap, required this.s});

  @override
  Widget build(BuildContext context) {
    return ChunkyButton(width: 44 * s, height: 38 * s, radius: 14, depth: 5, color: color, onTap: onTap, child: Icon(icon, color: Colors.white, size: 22 * s));
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  final Color color;
  final double s;
  const _Stat({required this.label, required this.value, required this.color, required this.s});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: EdgeInsets.symmetric(vertical: 10 * s, horizontal: 6 * s),
      child: Column(
        children: [
          FittedBox(child: Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 17 * s))),
          SizedBox(height: 2 * s),
          Text(label, style: TextStyle(color: Colors.white.o(0.65), fontWeight: FontWeight.w700, fontSize: 11 * s)),
        ],
      ),
    );
  }
}
