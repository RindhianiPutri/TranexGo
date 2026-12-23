import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF8F5FF),
            Color(0xFFF0E9FF),
            Color(0xFFFFFFFF),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -95,
            right: -70,
            child: _orb(230, const Color(0xFFDCD0FF).withOpacity(.45)),
          ),
          Positioned(
            bottom: -110,
            left: -75,
            child: _orb(260, const Color(0xFFE8DFFF).withOpacity(.5)),
          ),
          child,
        ],
      ),
    );
  }

  Widget _orb(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
