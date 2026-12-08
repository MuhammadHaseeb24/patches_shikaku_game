import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../core/ui.dart';
import '../providers/app_state.dart';
import '../services/audio_service.dart';
import '../widgets/animated_background.dart';
import '../widgets/glass.dart';
import '../widgets/logo.dart';
import 'main_shell.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3000))..forward();

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final app = context.read<AppState>();
    await Future.wait([
      AudioService.instance.init().then((_) => AudioService.instance.configure(
            sound: app.soundOn,
            music: app.musicOn,
            voice: app.voiceOn,
            sfxVolume: app.sfxVol,
            musicVolume: app.musicVol,
            voiceVolume: app.voiceVol,
          )),
      Future.delayed(const Duration(milliseconds: 3300)),
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(fadeRoute(app.onboardingDone ? const MainShell() : const OnboardingScreen()));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = uiScale(context);
    const title = 'PATCHES';
    return Scaffold(
      body: AnimatedBackground(
        top: SpaceColors.spaceTop,
        bottom: const Color(0xFF2A1F7A),
        accent: const Color(0xFF4DE1FF),
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final v = _c.value;
              return Column(
                children: [
                  const Spacer(flex: 3),
                  PatchesLogo(size: 160 * s, progress: cl(v / 0.55, 0.0, 1.0)),
                  SizedBox(height: 22 * s),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(title.length, (i) {
                      final t = Curves.easeOutBack.transform(cl((v - (0.5 + i * 0.04)) / 0.18, 0.0, 1.0));
                      return Opacity(
                        opacity: cl(t, 0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(0, (1 - t) * 30),
                          child: GlowText(title[i], size: 44 * s, color: AppColors.blocks[i % 5], letterSpacing: 4),
                        ),
                      );
                    }),
                  ),
                  SizedBox(height: 14 * s),
                  Opacity(
                    opacity: cl((v - 0.75) / 0.2, 0.0, 1.0),
                    child: Text('FILL THE BOARD  •  10,000 LEVELS', style: TextStyle(color: Colors.white.o(0.9), fontWeight: FontWeight.w700, letterSpacing: 2, fontSize: 12 * s)),
                  ),
                  const Spacer(flex: 3),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 60 * s),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: v,
                        minHeight: 8 * s,
                        backgroundColor: Colors.white.o(0.2),
                        valueColor: const AlwaysStoppedAnimation(Color(0xFFFFC145)),
                      ),
                    ),
                  ),
                  SizedBox(height: 10 * s),
                  Text('Loading puzzles…', style: TextStyle(color: Colors.white.o(0.7), fontSize: 12 * s)),
                  SizedBox(height: 34 * s),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
