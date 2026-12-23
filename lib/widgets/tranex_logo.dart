import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class TranexLogo extends StatelessWidget {
  final bool compact;
  const TranexLogo({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 42 : 48,
          height: compact ? 42 : 48,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.lavender, AppColors.lavenderDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: AppColors.lavender.withOpacity(.22),
                blurRadius: 16,
                offset: const Offset(0, 7),
              )
            ],
          ),
          child: const Icon(Icons.directions_bus_rounded, color: Colors.white, size: 27),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'tranex',
              style: TextStyle(
                fontSize: compact ? 22 : 25,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
                letterSpacing: -.7,
              ),
            ),
            if (!compact)
              const Text(
                'Perjalanan lebih mudah',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
          ],
        ),
      ],
    );
  }
}
