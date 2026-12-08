import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../providers/app_state.dart';
import '../services/audio_service.dart';
import '../widgets/animated_background.dart';
import '../widgets/glass.dart';
import 'main_shell.dart';
import 'onboarding_screen.dart';

class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String? sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchRow({required this.icon, required this.color, required this.label, this.sub, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: color.o(0.18), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: Colors.white)),
                if (sub != null) Text(sub!, style: TextStyle(fontSize: 12, color: Colors.white.o(0.6), fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          Switch.adaptive(value: value, activeColor: color, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onEnd;
  const _SliderRow({required this.icon, required this.color, required this.label, required this.value, required this.onChanged, required this.onEnd});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        SizedBox(width: 62, child: Text(label, style: TextStyle(color: Colors.white.o(0.8), fontWeight: FontWeight.w700, fontSize: 13))),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(activeTrackColor: color, thumbColor: color, inactiveTrackColor: Colors.white.o(0.15), overlayColor: color.o(0.2), trackHeight: 5),
            child: Slider(value: value, onChanged: onChanged, onChangeEnd: onEnd),
          ),
        ),
        SizedBox(width: 38, child: Text('${(value * 100).round()}%', textAlign: TextAlign.right, style: TextStyle(color: Colors.white.o(0.7), fontWeight: FontWeight.w700, fontSize: 12))),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<Widget> children;
  const _Section({required this.title, required this.icon, required this.color, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(title.toUpperCase(), style: TextStyle(color: color, fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 12.5)),
            ]),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = uiScale(context);
    return AnimatedBackground(
      top: SpaceColors.spaceTop,
      bottom: const Color(0xFF241A66),
      accent: AppColors.btnPurple,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: EdgeInsets.fromLTRB(18 * s, 12 * s, 18 * s, navBarSpace(context) + 10),
              children: [
                GlowText('SETTINGS', size: 28 * s, color: AppColors.btnPurple, letterSpacing: 4),
                SizedBox(height: 14 * s),
                _Section(
                  title: 'Sound & voice',
                  icon: Icons.graphic_eq_rounded,
                  color: AppColors.btnBlue,
                  children: [
                    _SwitchRow(icon: Icons.volume_up_rounded, color: AppColors.btnBlue, label: 'Sound effects', value: app.soundOn, onChanged: app.setSound),
                    _SliderRow(icon: Icons.volume_down_rounded, color: AppColors.btnBlue, label: 'Effects', value: app.sfxVol, onChanged: (v) => app.setSfxVol(v), onEnd: (v) {
                      app.setSfxVol(v, save: true);
                      AudioService.instance.sfx(Sfx.place);
                    }),
                    const Divider(color: Colors.white12, height: 18),
                    _SwitchRow(icon: Icons.music_note_rounded, color: AppColors.btnPurple, label: 'Music', value: app.musicOn, onChanged: app.setMusic),
                    _SliderRow(icon: Icons.volume_down_rounded, color: AppColors.btnPurple, label: 'Music', value: app.musicVol, onChanged: (v) => app.setMusicVol(v), onEnd: (v) => app.setMusicVol(v, save: true)),
                    const Divider(color: Colors.white12, height: 18),
                    _SwitchRow(icon: Icons.record_voice_over_rounded, color: AppColors.btnPink, label: 'Announcer voice', sub: 'Talks to you during the game', value: app.voiceOn, onChanged: app.setVoice),
                    _SliderRow(icon: Icons.volume_down_rounded, color: AppColors.btnPink, label: 'Voice', value: app.voiceVol, onChanged: (v) => app.setVoiceVol(v), onEnd: (v) {
                      app.setVoiceVol(v, save: true);
                      AudioService.instance.speak('Hello! This is your announcer.');
                    }),
                    _SwitchRow(icon: Icons.campaign_rounded, color: AppColors.btnOrange, label: 'Level intro', sub: 'Voice + whoosh at every level start', value: app.introVoice, onChanged: app.setIntroVoice),
                    _SwitchRow(icon: Icons.emoji_emotions_rounded, color: AppColors.btnGreen, label: 'Reactions', sub: 'Tips on mistakes, hints and progress', value: app.reactVoice, onChanged: app.setReactVoice),
                  ],
                ),
                _Section(
                  title: 'Gameplay',
                  icon: Icons.gamepad_rounded,
                  color: AppColors.btnGreen,
                  children: [
                    _SwitchRow(icon: Icons.vibration_rounded, color: AppColors.btnOrange, label: 'Vibration', value: app.hapticsOn, onChanged: app.setHaptics),
                    _SwitchRow(icon: Icons.timer_outlined, color: AppColors.btnBlue, label: 'Show timer', value: app.showTimer, onChanged: app.setShowTimer),
                    _SwitchRow(icon: Icons.straighten_rounded, color: AppColors.btnGreen, label: 'Size label while dragging', sub: 'Shows e.g. 2×3 = 6', value: app.showSize, onChanged: app.setShowSize),
                    _SwitchRow(icon: Icons.celebration_rounded, color: AppColors.btnPink, label: 'Confetti', value: app.confettiOn, onChanged: app.setConfetti),
                  ],
                ),
                _Section(
                  title: 'Help & data',
                  icon: Icons.info_outline_rounded,
                  color: AppColors.btnOrange,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.school_rounded, color: AppColors.btnBlue),
                      title: const Text('Replay tutorial', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white54),
                      onTap: () => Navigator.of(context).push(fadeRoute(const OnboardingScreen(replay: true))),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFF6B6B)),
                      title: const Text('Reset progress', style: TextStyle(color: Color(0xFFFF8A8A), fontWeight: FontWeight.w800)),
                      onTap: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Reset progress?'),
                            content: const Text('All unlocked levels, stars, streak and best times will be erased.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset', style: TextStyle(color: Colors.red))),
                            ],
                          ),
                        );
                        if (ok == true && context.mounted) await context.read<AppState>().resetProgress();
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('Patches v2.1  •  10,000 levels', style: TextStyle(color: Colors.white.o(0.45), fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Four quick switches used in the in-game pause menu (dark panel).
class QuickToggles extends StatelessWidget {
  const QuickToggles({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SwitchRow(icon: Icons.volume_up_rounded, color: AppColors.btnBlue, label: 'Sound effects', value: app.soundOn, onChanged: app.setSound),
        _SwitchRow(icon: Icons.music_note_rounded, color: AppColors.btnPurple, label: 'Music', value: app.musicOn, onChanged: app.setMusic),
        _SwitchRow(icon: Icons.record_voice_over_rounded, color: AppColors.btnPink, label: 'Voice', value: app.voiceOn, onChanged: app.setVoice),
        _SwitchRow(icon: Icons.vibration_rounded, color: AppColors.btnOrange, label: 'Vibration', value: app.hapticsOn, onChanged: app.setHaptics),
      ],
    );
  }
}
