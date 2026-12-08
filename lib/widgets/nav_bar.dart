import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../providers/app_state.dart';
import '../services/audio_service.dart';

class NavItemData {
  final IconData icon;
  final String label;
  final Color color;
  const NavItemData(this.icon, this.label, this.color);
}

/// Floating glass bottom navigation bar with glowing, expanding active tab.
class GlowNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  final List<NavItemData> items;
  const GlowNavBar({super.key, required this.index, required this.onChanged, required this.items});

  @override
  Widget build(BuildContext context) {
    final s = uiScale(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16 * s, 0, 16 * s, 10 * s),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Container(
              padding: EdgeInsets.all(6 * s),
              decoration: BoxDecoration(
                color: const Color(0xFF0E1238).o(0.92),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: Colors.white.o(0.16), width: 1.3),
                boxShadow: [BoxShadow(color: Colors.black.o(0.45), blurRadius: 24, offset: const Offset(0, 8))],
              ),
              child: Row(
                children: List.generate(items.length, (i) {
                  final it = items[i];
                  final on = i == index;
                  return Expanded(
                    flex: on ? 5 : 3,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (i == index) return;
                        AudioService.instance.sfx(Sfx.swipe);
                        context.read<AppState>().haptic(() {});
                        onChanged(i);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        height: 50 * s,
                        margin: EdgeInsets.symmetric(horizontal: 2 * s),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26),
                          gradient: on ? LinearGradient(colors: [it.color, it.color.darken(0.12)]) : null,
                          boxShadow: on ? [BoxShadow(color: it.color.o(0.55), blurRadius: 16)] : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: on ? 1.1 : 1.0,
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutBack,
                              child: Icon(it.icon, size: 25 * s, color: on ? Colors.white : Colors.white.o(0.55)),
                            ),
                            if (on)
                              Flexible(
                                child: Padding(
                                  padding: EdgeInsets.only(left: 6 * s),
                                  child: Text(it.label, maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5 * s)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
