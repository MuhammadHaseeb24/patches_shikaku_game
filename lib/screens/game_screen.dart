import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import '../widgets/puzzle_board.dart';
import 'level_complete_overlay.dart';

class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, game, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF4F6F8),
          body: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    // Top bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 6, 12, 4),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.arrow_back_rounded, size: 26),
                            color: const Color(0xFF1A1A2E),
                          ),
                          Expanded(
                            child: Text(
                              'Level ${game.level?.levelNumber ?? "-"}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1A1A2E),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.timer_outlined, size: 16, color: Color(0xFF4D96FF)),
                                const SizedBox(width: 5),
                                Text(
                                  game.formattedTime,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: Color(0xFF1A1A2E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Board
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: const PuzzleBoard(),
                      ),
                    ),

                    // Bottom controls – Undo + Hint (exactly like LinkedIn)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
                      child: Row(
                        children: [
                          Expanded(
                            child: _BottomButton(
                              label: 'Undo',
                              enabled: game.canUndo,
                              onTap: game.canUndo ? () => game.undo() : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _BottomButton(
                              label: 'Hint',
                              enabled: !game.isComplete,
                              onTap: !game.isComplete ? () => game.useHint() : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                if (game.showCompleteOverlay)
                  LevelCompleteOverlay(
                    time: game.formattedTime,
                    level: game.level?.levelNumber ?? 0,
                    onNext: () {
                      game.dismissCompleteOverlay();
                      game.nextLevel();
                    },
                    onHome: () {
                      game.dismissCompleteOverlay();
                      Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BottomButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final VoidCallback? onTap;

  const _BottomButton({
    required this.label,
    required this.enabled,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      elevation: 0,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: enabled ? const Color(0xFFD0D5DD) : const Color(0xFFE8ECF0),
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
              color: enabled ? const Color(0xFF1A1A2E) : Colors.grey.shade400,
            ),
          ),
        ),
      ),
    );
  }
}
