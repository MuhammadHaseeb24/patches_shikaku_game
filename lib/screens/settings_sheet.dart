import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/app_state.dart';

/// The four on/off switches, reused by the settings sheet and the pause menu.
class SettingsRows extends StatelessWidget {
  const SettingsRows({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    Widget row(IconData icon, Color color, String label, bool value, ValueChanged<bool> onChanged) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: color.o(0.15), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink))),
            Switch.adaptive(value: value, activeColor: AppColors.btnGreen, onChanged: onChanged),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row(Icons.volume_up_rounded, AppColors.btnBlue, 'Sound effects', app.soundOn, app.setSound),
        row(Icons.music_note_rounded, AppColors.btnPurple, 'Music', app.musicOn, app.setMusic),
        row(Icons.record_voice_over_rounded, AppColors.btnPink, 'Voice', app.voiceOn, app.setVoice),
        row(Icons.vibration_rounded, AppColors.btnOrange, 'Vibration', app.hapticsOn, app.setHaptics),
      ],
    );
  }
}

Future<void> showSettingsSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => const _SettingsBody(),
  );
}

class _SettingsBody extends StatelessWidget {
  const _SettingsBody();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 44, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(3))),
                const SizedBox(height: 14),
                const Text('Settings', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.ink)),
                const SizedBox(height: 10),
                const SettingsRows(),
                const Divider(height: 28),
                TextButton.icon(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Reset progress?'),
                        content: const Text('All unlocked levels, stars and best times will be erased.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset', style: TextStyle(color: Colors.red))),
                        ],
                      ),
                    );
                    if (ok == true && context.mounted) {
                      await context.read<AppState>().resetProgress();
                    }
                  },
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                  label: const Text('Reset progress', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 4),
                Text('Patches v2.0  •  10,000 levels', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
