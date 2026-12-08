import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/nav.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../providers/app_state.dart';
import '../providers/game_provider.dart';
import '../services/level_generator.dart';
import '../widgets/animated_background.dart';
import '../widgets/chunky.dart';
import '../widgets/confetti.dart';
import '../widgets/glass.dart';
import '../widgets/level_banner.dart';
import '../widgets/level_complete_overlay.dart';
import '../widgets/puzzle_board.dart';
import 'settings_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameProvider _game;

  @override
  void initState() {
    super.initState();
    _game = context.read<GameProvider>();
  }

  @override
  void dispose() {
    _game.suspend();
    super.dispose();
  }

  void _menu() {
    _game.setPaused(true);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0E1238),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: Colors.white.o(0.15), width: 1.3),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 44, height: 5, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(3))),
                  const SizedBox(height: 14),
                  const GlowText('PAUSED', size: 24, color: AppColors.btnPurple, letterSpacing: 4),
                  const SizedBox(height: 8),
                  const QuickToggles(),
                  const SizedBox(height: 14),
                  ChunkyButton(width: double.infinity, height: 52, color: AppColors.btnGreen, onTap: () => Navigator.pop(ctx), child: const ButtonLabel('RESUME', icon: Icons.play_arrow_rounded)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ChunkyButton(
                          height: 46,
                          radius: 14,
                          depth: 5,
                          color: AppColors.btnPink,
                          onTap: () {
                            Navigator.pop(ctx);
                            _game.restart();
                          },
                          child: const ButtonLabel('Restart', icon: Icons.replay_rounded, size: 15),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChunkyButton(
                          height: 46,
                          radius: 14,
                          depth: 5,
                          color: AppColors.btnGrey,
                          onTap: () {
                            Navigator.pop(ctx);
                            Navigator.of(context).pop();
                          },
                          child: const ButtonLabel('Home', icon: Icons.home_rounded, size: 15),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ).whenComplete(() => _game.setPaused(false));
  }

  void _toMap() {
    Navigator.of(context).popUntil((r) => r.isFirst);
    shellTab.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameProvider>();
    final app = context.watch<AppState>();
    final level = game.level;
    if (level == null) return const Scaffold();

    final s = uiScale(context);
    final theme = WorldTheme.of(level.levelNumber);
    final size = MediaQuery.sizeOf(context);
    final landscape = size.width > size.height * 1.1;
    final accent = theme.dark ? const Color(0xFF4DE1FF) : theme.accent.lighten(0.2);
    final diff = LevelGenerator.difficulty(level.levelNumber);

    Widget timerPill() => GlassCard(
          radius: 20,
          padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 7 * s),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.timer_outlined, size: 18 * s, color: AppColors.btnBlue),
              SizedBox(width: 5 * s),
              ValueListenableBuilder<int>(
                valueListenable: game.seconds,
                builder: (_, v, __) => Text(GameProvider.fmt(v), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15 * s, color: Colors.white, fontFeatures: const [FontFeature.tabularFigures()])),
              ),
            ],
          ),
        );

    Widget title() => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlowText('LEVEL ${level.levelNumber}', size: 19 * s, color: accent, letterSpacing: 2),
            Text('$diff · ${level.cols}×${level.rows}', style: TextStyle(fontSize: 12 * s, fontWeight: FontWeight.w700, color: Colors.white.o(0.7))),
          ],
        );

    Widget iconBtn(IconData icon, Color color, VoidCallback onTap) => ChunkyButton(
          width: 46 * s,
          height: 42 * s,
          radius: 14,
          depth: 5,
          color: color,
          onTap: onTap,
          child: Icon(icon, color: Colors.white, size: 24 * s),
        );

    Widget progressBar() => ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 10 * s,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: game.progress),
              duration: const Duration(milliseconds: 300),
              builder: (_, v, __) => Stack(
                children: [
                  Container(color: Colors.white.o(0.14)),
                  FractionallySizedBox(
                    widthFactor: cl(v, 0.0, 1.0),
                    child: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.btnGreen, Color(0xFF4DE1FF)]))),
                  ),
                ],
              ),
            ),
          ),
        );

    Widget actions({required bool vertical}) {
      final undo = ChunkyButton(height: 50 * s, color: AppColors.btnBlue, onTap: game.canUndo ? game.undo : null, child: ButtonLabel('Undo', icon: Icons.undo_rounded, size: 15 * s));
      final hint = ChunkyButton(height: 50 * s, color: AppColors.btnOrange, onTap: game.isComplete ? null : game.useHint, child: ButtonLabel('Hint', icon: Icons.lightbulb_rounded, size: 15 * s));
      final restart = ChunkyButton(height: 50 * s, color: AppColors.btnPink, onTap: game.restart, child: ButtonLabel('Restart', icon: Icons.replay_rounded, size: 15 * s));
      if (vertical) {
        return Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: double.infinity, child: undo),
          SizedBox(height: 6 * s),
          SizedBox(width: double.infinity, child: hint),
          SizedBox(height: 6 * s),
          SizedBox(width: double.infinity, child: restart),
        ]);
      }
      return Row(children: [
        Expanded(child: undo),
        SizedBox(width: 10 * s),
        Expanded(child: hint),
        SizedBox(width: 10 * s),
        Expanded(child: restart),
      ]);
    }

    Widget body;
    if (landscape) {
      body = Row(
        children: [
          const Expanded(child: PuzzleBoard()),
          SizedBox(
            width: (size.width * 0.34).clamp(220.0, 320.0).toDouble(),
            child: Padding(
              padding: EdgeInsets.fromLTRB(4 * s, 8 * s, 16 * s, 8 * s),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [iconBtn(Icons.arrow_back_rounded, AppColors.btnBlue, () => Navigator.of(context).pop()), iconBtn(Icons.pause_rounded, AppColors.btnPurple, _menu)]),
                    SizedBox(height: 12 * s),
                    title(),
                    if (app.showTimer) ...[SizedBox(height: 10 * s), timerPill()],
                    SizedBox(height: 12 * s),
                    progressBar(),
                    SizedBox(height: 16 * s),
                    actions(vertical: true),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    } else {
      body = Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(12 * s, 6 * s, 12 * s, 0),
            child: Row(
              children: [
                iconBtn(Icons.arrow_back_rounded, AppColors.btnBlue, () => Navigator.of(context).pop()),
                Expanded(child: Center(child: title())),
                if (app.showTimer) ...[timerPill(), SizedBox(width: 8 * s)],
                iconBtn(Icons.pause_rounded, AppColors.btnPurple, _menu),
              ],
            ),
          ),
          Padding(padding: EdgeInsets.fromLTRB(22 * s, 10 * s, 22 * s, 0), child: progressBar()),
          const Expanded(child: PuzzleBoard()),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(padding: EdgeInsets.fromLTRB(20 * s, 0, 20 * s, 12 * s), child: actions(vertical: false)),
            ),
          ),
        ],
      );
    }

    final best = app.bestTimes[level.levelNumber];
    return Scaffold(
      body: Stack(
        children: [
          AnimatedBackground(top: SpaceColors.spaceTop, bottom: SpaceColors.spaceBottom(theme), accent: accent, child: SafeArea(child: body)),
          if (game.bannerId > 0 && !game.isComplete)
            Positioned.fill(
              child: LevelBanner(
                key: ValueKey<int>(game.bannerId),
                level: level.levelNumber,
                subtitle: (level.levelNumber - 1) % 100 == 0 ? 'WORLD ${WorldTheme.worldNumber(level.levelNumber)} · ${theme.name.toUpperCase()}' : diff.toUpperCase(),
                color: accent,
              ),
            ),
          if (game.showCompleteOverlay)
            Positioned.fill(
              child: LevelCompleteOverlay(
                level: level.levelNumber,
                time: GameProvider.fmt(game.seconds.value),
                best: best == null ? null : GameProvider.fmt(best),
                newBest: game.newBest,
                stars: game.earnedStars,
                hasNext: game.hasNext,
                onNext: game.nextLevel,
                onReplay: game.restart,
                onMap: _toMap,
              ),
            ),
          if (game.isComplete && app.confettiOn) Positioned.fill(child: ConfettiBurst(key: ValueKey('${level.levelNumber}_${game.celebrateMs}'))),
        ],
      ),
    );
  }
}
