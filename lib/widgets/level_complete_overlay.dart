import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../services/audio_service.dart';
import 'chunky.dart';
import 'glass.dart';

class LevelCompleteOverlay extends StatefulWidget {
  final int level;
  final String time;
  final String? best;
  final bool newBest;
  final int stars;
  final bool hasNext;
  final VoidCallback onNext;
  final VoidCallback onReplay;
  final VoidCallback onMap;

  const LevelCompleteOverlay({
    super.key,
    required this.level,
    required this.time,
    required this.best,
    required this.newBest,
    required this.stars,
    required this.hasNext,
    required this.onNext,
    required this.onReplay,
    required this.onMap,
  });

  @override
  State<LevelCompleteOverlay> createState() => _LevelCompleteOverlayState();
}

class _LevelCompleteOverlayState extends State<LevelCompleteOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..forward();

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < widget.stars; i++) {
      Future.delayed(Duration(milliseconds: 500 + i * 380), () {
        if (mounted) AudioService.instance.sfx(Sfx.star);
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = uiScale(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final cardT = Curves.easeOutBack.transform(cl(_c.value / 0.3, 0.0, 1.0));
        return Container(
          color: Colors.black.o(0.55 * cl(_c.value / 0.2, 0.0, 1.0)),
          alignment: Alignment.center,
          child: SingleChildScrollView(
            child: Transform.scale(
              scale: 0.6 + 0.4 * cardT,
              child: Opacity(
                opacity: cl(cardT, 0.0, 1.0),
                child: Container(
                  width: 330 * s,
                  margin: const EdgeInsets.all(16),
                  padding: EdgeInsets.fromLTRB(22 * s, 22 * s, 22 * s, 16 * s),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F1440),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: AppColors.btnGreen.o(0.7), width: 1.6),
                    boxShadow: [BoxShadow(color: AppColors.btnGreen.o(0.35), blurRadius: 34)],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GlowText('LEVEL COMPLETE', size: 23 * s, color: AppColors.btnGreen, letterSpacing: 2),
                      SizedBox(height: 4 * s),
                      Text('Level ${widget.level}', style: TextStyle(fontSize: 15 * s, color: Colors.white.o(0.65), fontWeight: FontWeight.w600)),
                      SizedBox(height: 14 * s),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(3, (i) {
                          final t = Curves.elasticOut.transform(cl((_c.value - (0.28 + i * 0.16)) / 0.3, 0.0, 1.0));
                          final earned = i < widget.stars;
                          return Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4 * s),
                            child: Transform.translate(
                              offset: Offset(0, i == 1 ? -10 * s : 0),
                              child: Transform.scale(
                                scale: earned ? t : 1.0,
                                child: Icon(
                                  Icons.star_rounded,
                                  size: (i == 1 ? 74 : 60) * s,
                                  color: earned ? const Color(0xFFFFC145) : Colors.white.o(0.14),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      SizedBox(height: 12 * s),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 18 * s, vertical: 10 * s),
                        decoration: BoxDecoration(color: Colors.white.o(0.08), borderRadius: BorderRadius.circular(16)),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.timer_outlined, size: 20, color: AppColors.btnBlue),
                                const SizedBox(width: 8),
                                Text('Time  ${widget.time}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16 * s, color: Colors.white)),
                              ],
                            ),
                            if (widget.newBest)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('New best time!', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13 * s, color: AppColors.btnOrange)),
                              )
                            else if (widget.best != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('Best  ${widget.best}', style: TextStyle(fontSize: 13 * s, color: Colors.white.o(0.6), fontWeight: FontWeight.w600)),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(height: 18 * s),
                      SizedBox(
                        width: double.infinity,
                        child: widget.hasNext
                            ? ChunkyButton(color: AppColors.btnGreen, height: 54 * s, onTap: widget.onNext, child: ButtonLabel('NEXT LEVEL', icon: Icons.arrow_forward_rounded, size: 18 * s))
                            : ChunkyButton(color: AppColors.btnPurple, height: 54 * s, onTap: widget.onMap, child: ButtonLabel('YOU FINISHED ALL!', icon: Icons.emoji_events_rounded, size: 17 * s)),
                      ),
                      SizedBox(height: 6 * s),
                      Row(
                        children: [
                          Expanded(child: ChunkyButton(color: AppColors.btnBlue, height: 44 * s, radius: 14, depth: 5, onTap: widget.onReplay, child: ButtonLabel('Replay', icon: Icons.replay_rounded, size: 15 * s))),
                          SizedBox(width: 10 * s),
                          Expanded(child: ChunkyButton(color: AppColors.btnGrey, height: 44 * s, radius: 14, depth: 5, onTap: widget.onMap, child: ButtonLabel('Map', icon: Icons.map_rounded, size: 15 * s))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
