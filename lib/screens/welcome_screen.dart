import 'package:flutter/material.dart';

import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const Color _purple = Color(0xFF17365D);
  static const Color _purpleDark = Color(0xFF17365D);
  static const Color _blue = Color(0xFF2878B8);
  static const Color _ink = Color(0xFF172B4D);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _softPurple = Color(0xFFEFF6FF);

  void _openLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  // Login khusus admin.
  void _openAdminLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(isAdminLogin: true),
      ),
    );
  }

  void _openRegister(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const RegisterScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 850;

            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 42 : 22,
                  vertical: wide ? 32 : 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 1080,
                  ),
                  child: wide
                      ? Row(
                          children: [
                            Expanded(
                              flex: 10,
                              child: _welcomeContent(
                                context,
                                wide: true,
                              ),
                            ),
                            const SizedBox(width: 60),
                            Expanded(
                              flex: 11,
                              child: _travelPanel(),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _welcomeContent(
                              context,
                              wide: false,
                            ),
                            const SizedBox(height: 36),
                            _travelPanel(),
                            const SizedBox(height: 24),
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _backgroundCircle({
    required double size,
    required Color color,
  }) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  // LOGO TRANEXGO

  Widget _brandLogo() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_purple, _blue],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.directions_bus_rounded,
            color: Colors.white,
            size: 25,
          ),
        ),
        const SizedBox(width: 11),
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Tranex',
                style: TextStyle(color: _ink),
              ),
              TextSpan(
                text: 'Go',
                style: TextStyle(color: _purple),
              ),
            ],
          ),
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.1,
          ),
        ),
      ],
    );
  }

  // KONTEN WELCOME

  Widget _welcomeContent(
    BuildContext context, {
    required bool wide,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _brandLogo(),
        SizedBox(height: wide ? 60 : 41),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFEFEAFF),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: const Color(0xFFE2DAFF),
            ),
          ),
          child: const Text(
            'TRANEXGO  •  LUBUK BASUNG EXPRESS',
            style: TextStyle(
              color: _purpleDark,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.65,
            ),
          ),
        ),
        const SizedBox(height: 23),
        Text.rich(
          TextSpan(
            children: const [
              TextSpan(text: 'Perjalanan\n'),
              TextSpan(
                text: 'Lebih Mudah,',
                style: TextStyle(color: _purple),
              ),
              TextSpan(text: '\nHidup Lebih Dekat.'),
            ],
          ),
          style: TextStyle(
            color: _ink,
            fontSize: wide ? 43 : 35,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.6,
            height: 1.17,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Pesan tiket perjalanan Padang, Pariaman, '
          'Tiku hingga Lubuk Basung dengan lebih '
          'mudah dan nyaman.',
          style: TextStyle(
            color: _muted,
            fontSize: 14,
            height: 1.8,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 24),
        const Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            _FeatureChip(
              icon: Icons.confirmation_number_outlined,
              label: 'Tiket digital',
            ),
            _FeatureChip(
              icon: Icons.event_seat_outlined,
              label: 'Pilih kursi',
            ),
            _FeatureChip(
              icon: Icons.route_outlined,
              label: 'Pilihan rute',
            ),
          ],
        ),
        const SizedBox(height: 34),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 410),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                height: 53,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_purple, _blue],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: _purple.withValues(alpha: 0.20),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () => _openLogin(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    'Masuk ke Akun',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 53,
                child: OutlinedButton(
                  onPressed: () => _openRegister(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _purple,
                    backgroundColor: Colors.white.withValues(alpha: 0.85),
                    side: const BorderSide(
                      color: Color(0xFFD9D0FF),
                      width: 1.3,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    'Buat Akun Baru',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Tombol login admin.
              SizedBox(
                width: double.infinity,
                height: 53,
                child: OutlinedButton.icon(
                  onPressed: () => _openAdminLogin(context),
                  icon: const Icon(
                    Icons.admin_panel_settings_outlined,
                    size: 20,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ink,
                    backgroundColor: Colors.white.withValues(alpha: 0.85),
                    side: const BorderSide(
                      color: Color(0xFFD9D7E8),
                      width: 1.3,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  label: const Text(
                    'Masuk sebagai Admin',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        const Text(
          'PT Lubuk Basung Express',
          style: TextStyle(
            color: _muted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // PANEL PERJALANAN

  Widget _travelPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.white,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF54438E).withValues(alpha: 0.07),
            blurRadius: 35,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: _softPurple,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.route_rounded,
                  color: _purple,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rute Perjalanan',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Padang — Lubuk Basung',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFF1ECFF),
                  Color(0xFFF8F6FF),
                  Color(0xFFEEF5FF),
                ],
              ),
              borderRadius: BorderRadius.circular(23),
            ),
            child: Column(
              children: [
                Container(
                  width: 106,
                  height: 106,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.directions_bus_filled_rounded,
                    size: 62,
                    color: _purple,
                  ),
                ),
                const SizedBox(height: 15),
                const Text(
                  'Siap untuk berangkat?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Tentukan tujuan dan pilih perjalananmu.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: _border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'JALUR PERJALANAN',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(height: 17),
                _RouteStop(
                  city: 'Padang',
                  description: 'Titik keberangkatan',
                  first: true,
                ),
                _RouteStop(
                  city: 'Pariaman',
                  description: 'Titik pemberhentian',
                ),
                _RouteStop(
                  city: 'Tiku',
                  description: 'Titik pemberhentian',
                ),
                _RouteStop(
                  city: 'Lubuk Basung',
                  description: 'Tujuan akhir',
                  last: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
          const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: _purple,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tersedia perjalanan dua arah',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// CHIP FITUR

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.80),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: const Color(0xFFE9E7F5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: const Color(0xFF7965E8),
            size: 17,
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF24213D),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// TITIK RUTE

class _RouteStop extends StatelessWidget {
  final String city;
  final String description;
  final bool first;
  final bool last;

  const _RouteStop({
    required this.city,
    required this.description,
    this.first = false,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        first || last ? const Color(0xFF17365D) : const Color(0xFF2878B8);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: first || last ? color : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color,
                      width: 3,
                    ),
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      constraints: const BoxConstraints(
                        minHeight: 39,
                      ),
                      color: const Color(0xFFBFDBFE),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: last ? 0 : 21,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    city,
                    style: const TextStyle(
                      color: Color(0xFF24213D),
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      color: Color(0xFF89869F),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (first || last)
            Text(
              first ? 'AWAL' : 'AKHIR',
              style: const TextStyle(
                color: Color(0xFF17365D),
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
        ],
      ),
    );
  }
}
