import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AuthCard extends StatelessWidget {
  final Widget child;
  const AuthCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 470),
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.96),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.white.withOpacity(.9)),
        boxShadow: [
          BoxShadow(
            color: AppColors.lavenderDark.withOpacity(.09),
            blurRadius: 35,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: child,
    );
  }
}
