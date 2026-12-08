import 'dart:math' as math;
import 'package:flutter/material.dart';

double uiScale(BuildContext c) {
  final s = MediaQuery.sizeOf(c);
  final m = math.min(s.width, s.height);
  final v = m / 400.0;
  return v < 0.78 ? 0.78 : (v > 1.45 ? 1.45 : v);
}

Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      pageBuilder: (_, __, ___) => page,
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: CurvedAnimation(parent: a, curve: Curves.easeOut), child: child),
    );
