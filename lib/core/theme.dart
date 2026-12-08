import 'package:flutter/material.dart';

double cl(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);
int cli(int v, int lo, int hi) => v < lo ? lo : (v > hi ? hi : v);

extension ColorX on Color {
  Color o(double opacity) => withAlpha(cli((opacity * 255).round(), 0, 255));

  Color darken([double amount = 0.15]) {
    final hsl = HSLColor.fromColor(this);
    return hsl.withLightness(cl(hsl.lightness - amount, 0.0, 1.0)).toColor();
  }

  Color lighten([double amount = 0.15]) {
    final hsl = HSLColor.fromColor(this);
    return hsl.withLightness(cl(hsl.lightness + amount, 0.0, 1.0)).toColor();
  }
}

class AppColors {
  static const Color ink = Color(0xFF1B1F4B);
  static const Color inkSoft = Color(0xFF4A4F8C);
  static const Color btnGreen = Color(0xFF38D27A);
  static const Color btnBlue = Color(0xFF4DA8FF);
  static const Color btnOrange = Color(0xFFFF9F43);
  static const Color btnPink = Color(0xFFFF6B8A);
  static const Color btnPurple = Color(0xFF8F6BFF);
  static const Color btnGrey = Color(0xFF9EA4C9);

  /// The 5 block colours (index = Cell.colorId).
  static const List<Color> blocks = [
    Color(0xFFFF6B8A), // coral
    Color(0xFFFFC145), // amber
    Color(0xFF3DDC97), // mint
    Color(0xFF4DA8FF), // sky
    Color(0xFFA66BFF), // violet
  ];
}

class WorldTheme {
  final String name;
  final Color bg;
  final Color bg2;
  final Color road;
  final Color accent;
  final bool dark;
  final int deco;

  const WorldTheme(this.name, this.bg, this.bg2, this.road, this.accent, this.dark, this.deco);

  static const List<WorldTheme> all = [
    WorldTheme('Sunny Meadow', Color(0xFF7ED6F5), Color(0xFFB8F2B0), Color(0xFFFFE9A8), Color(0xFF2E9E5B), false, 0),
    WorldTheme('Candy Land', Color(0xFFFFA8D3), Color(0xFFFFE0F0), Color(0xFFFFF3C4), Color(0xFFE0558F), false, 1),
    WorldTheme('Ocean Bay', Color(0xFF2E86DE), Color(0xFF74C0FC), Color(0xFFFFE8B0), Color(0xFF0B4F8A), true, 2),
    WorldTheme('Desert Dusk', Color(0xFFFF9A4D), Color(0xFFFFD58A), Color(0xFFFFF1D0), Color(0xFFB5521B), false, 3),
    WorldTheme('Enchanted Forest', Color(0xFF2F8F6B), Color(0xFF7FD6A0), Color(0xFFE8D9A0), Color(0xFF0F5238), true, 4),
    WorldTheme('Galaxy', Color(0xFF2A2468), Color(0xFF5B3FA6), Color(0xFFB7A8FF), Color(0xFFFFD86B), true, 5),
  ];

  static int worldNumber(int level) => (level - 1) ~/ 100 + 1;
  static WorldTheme of(int level) => all[((level - 1) ~/ 100) % all.length];

  /// Smoothly blended map background colour at a (fractional) level position.
  static Color bgAt(double pos) {
    final p = (pos < 0 ? 0.0 : pos) / 100.0;
    final w = p.floor();
    final f = p - w;
    final t = cl((f - 0.9) / 0.1, 0.0, 1.0);
    final a = all[w % all.length].bg;
    final b = all[(w + 1) % all.length].bg;
    return Color.lerp(a, b, t)!;
  }
}

/// Look of the 3D board. Index is stored in settings.
class BoardSkin {
  final String name;
  final Color slabTop, sideA, sideB, tileA, tileB, edge;
  final bool glow;
  const BoardSkin(this.name, this.slabTop, this.sideA, this.sideB, this.tileA, this.tileB, this.edge, this.glow);

  static const List<BoardSkin> all = [
    BoardSkin('Neon', Color(0xFF121846), Color(0xFF2A3380), Color(0xFF0A0E2C), Color(0xFF1B2262), Color(0xFF151B56), Color(0xFF4DE1FF), true),
    BoardSkin('Candy', Color(0xFFFFFFFF), Color(0xFFB9BEE6), Color(0xFF6E74B0), Color(0xFFF1F3FF), Color(0xFFE6EAFA), Color(0xFFFF6B8A), false),
    BoardSkin('Frost', Color(0xFFEAF6FF), Color(0xFFBFE3FA), Color(0xFF7FB6DA), Color(0xFFDDEEFB), Color(0xFFD0E6F6), Color(0xFF4DA8FF), false),
    BoardSkin('Sunset', Color(0xFF3A1E4D), Color(0xFF7A3C73), Color(0xFF2B1238), Color(0xFF4A2760), Color(0xFF42225A), Color(0xFFFF9F43), true),
  ];
}

extension SpaceColors on WorldTheme {
  static const Color spaceTop = Color(0xFF070A24);

  /// Dark futuristic background bottom colour, tinted by the world colour.
  static Color spaceBottom(WorldTheme t) => Color.lerp(const Color(0xFF191450), t.bg, 0.3)!;
}
