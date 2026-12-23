
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'theme/app_theme.dart';

// ==========================================================
// MAIN - TRANEXGO
// ==========================================================

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const TranexApp());
}

// ==========================================================
// APLIKASI UTAMA
// ==========================================================

class TranexApp extends StatefulWidget {
  const TranexApp({super.key});

  @override
  State<TranexApp> createState() => _TranexAppState();
}

class _TranexAppState extends State<TranexApp> {
  bool _isInitializing = true;

  String? _initializationError;

  @override
  void initState() {
    super.initState();

    _initializeFirebase();
  }

  // ========================================================
  // INISIALISASI FIREBASE
  // ========================================================

  Future<void> _initializeFirebase() async {
    if (mounted) {
      setState(() {
        _isInitializing = true;
        _initializationError = null;
      });
    }

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      debugPrint(
        'TranexGo: Firebase berhasil terhubung.',
      );

      if (!mounted) return;

      setState(() {
        _isInitializing = false;
        _initializationError = null;
      });
    } catch (error, stackTrace) {
      debugPrint(
        'TranexGo: Gagal menginisialisasi Firebase: $error',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      if (!mounted) return;

      setState(() {
        _isInitializing = false;
        _initializationError = error.toString();
      });
    }
  }

  // ========================================================
  // MENENTUKAN HALAMAN AWAL
  // ========================================================

  Widget _initialScreen() {
    // Firebase sedang dimuat.
    if (_isInitializing) {
      return const FirebaseLoadingScreen();
    }

    // Firebase gagal terhubung.
    if (_initializationError != null) {
      return FirebaseErrorScreen(
        errorMessage: _initializationError!,
        onRetry: _initializeFirebase,
      );
    }

    // Firebase berhasil terhubung.
    return const AuthGate();
  }

  // ========================================================
  // MATERIAL APP
  // ========================================================

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TranexGo',

      debugShowCheckedModeBanner: false,

      // Menggunakan design system terbaru.
      theme: AppTheme.light,

      themeMode: ThemeMode.light,

      // Halaman awal berdasarkan status Firebase.
      home: _initialScreen(),
    );
  }
}

// ==========================================================
// HALAMAN LOADING FIREBASE
// ==========================================================

class FirebaseLoadingScreen extends StatelessWidget {
  const FirebaseLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(
              AppSizes.spaceXL,
            ),

            child: Column(
              mainAxisSize: MainAxisSize.min,

              children: [
                // ==========================================
                // LOGO TRANEXGO
                // ==========================================

                Container(
                  width: 58,
                  height: 58,

                  decoration: BoxDecoration(
                    color: AppColors.navy,

                    borderRadius: BorderRadius.circular(
                      AppSizes.radiusLarge,
                    ),
                  ),

                  child: const Icon(
                    Icons.directions_bus_rounded,
                    color: AppColors.white,
                    size: 30,
                  ),
                ),

                const SizedBox(
                  height: AppSizes.spaceL,
                ),

                // ==========================================
                // NAMA APLIKASI
                // ==========================================

                const Text(
                  'TranexGo',

                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: AppSizes.fontHeading,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                ),

                const SizedBox(
                  height: AppSizes.spaceXS,
                ),

                const Text(
                  'Perjalanan lebih mudah, hidup lebih dekat.',

                  textAlign: TextAlign.center,

                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: AppSizes.fontSmall,
                    height: 1.5,
                  ),
                ),

                const SizedBox(
                  height: AppSizes.spaceXXL,
                ),

                // ==========================================
                // LOADING INDICATOR
                // ==========================================

                const SizedBox(
                  width: 24,
                  height: 24,

                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.navy,
                  ),
                ),

                const SizedBox(
                  height: AppSizes.spaceM,
                ),

                const Text(
                  'Menghubungkan layanan...',

                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: AppSizes.fontSmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================================
// HALAMAN ERROR FIREBASE
// ==========================================================

class FirebaseErrorScreen extends StatelessWidget {
  final String errorMessage;

  final Future<void> Function() onRetry;

  const FirebaseErrorScreen({
    super.key,
    required this.errorMessage,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(
              AppSizes.spaceXL,
            ),

            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 400,
              ),

              child: Container(
                width: double.infinity,

                padding: const EdgeInsets.all(
                  AppSizes.spaceXL,
                ),

                decoration: AppDecorations.card,

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    // ======================================
                    // ICON ERROR
                    // ======================================

                    Container(
                      width: 56,
                      height: 56,

                      decoration: BoxDecoration(
                        color: AppColors.blueSoft,

                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusLarge,
                        ),
                      ),

                      child: const Icon(
                        Icons.cloud_off_outlined,
                        size: 28,
                        color: AppColors.navy,
                      ),
                    ),

                    const SizedBox(
                      height: AppSizes.spaceL,
                    ),

                    // ======================================
                    // JUDUL
                    // ======================================

                    const Text(
                      'Koneksi belum tersedia',

                      textAlign: TextAlign.center,

                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: AppSizes.fontTitle,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),

                    const SizedBox(
                      height: AppSizes.spaceS,
                    ),

                    // ======================================
                    // DESKRIPSI
                    // ======================================

                    const Text(
                      'TranexGo belum dapat terhubung ke layanan '
                      'Firebase. Periksa koneksi internet Anda '
                      'dan coba kembali.',

                      textAlign: TextAlign.center,

                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(
                      height: AppSizes.spaceXL,
                    ),

                    // ======================================
                    // TOMBOL COBA LAGI
                    // ======================================

                    SizedBox(
                      width: double.infinity,

                      height: AppSizes.buttonHeight,

                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await onRetry();
                        },

                        icon: const Icon(
                          Icons.refresh_rounded,
                          size: 18,
                        ),

                        label: const Text(
                          'Coba Lagi',
                        ),

                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.navy,
                          foregroundColor: AppColors.white,

                          elevation: 0,

                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),

                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(
                              AppSizes.radiusMedium,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: AppSizes.spaceL,
                    ),

                    const Divider(),

                    // ======================================
                    // DETAIL ERROR
                    // ======================================

                    // Detail error disembunyikan secara default
                    // agar tampilan tetap bersih.

                    Theme(
                      data: Theme.of(context).copyWith(
                        dividerColor: Colors.transparent,
                      ),

                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,

                        childrenPadding:
                            const EdgeInsets.only(
                          bottom: AppSizes.spaceS,
                        ),

                        iconColor: AppColors.navy,

                        collapsedIconColor: AppColors.muted,

                        title: const Text(
                          'Detail kesalahan',

                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: AppSizes.fontSmall,
                            fontWeight: FontWeight.w500,
                          ),
                        ),

                        children: [
                          Container(
                            width: double.infinity,

                            padding: const EdgeInsets.all(
                              AppSizes.spaceM,
                            ),

                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,

                              borderRadius:
                                  BorderRadius.circular(
                                AppSizes.radiusMedium,
                              ),

                              border: Border.all(
                                color: AppColors.border,
                              ),
                            ),

                            child: SelectableText(
                              errorMessage,

                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: AppSizes.fontSmall,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(
                      height: AppSizes.spaceS,
                    ),

                    // ======================================
                    // FOOTER
                    // ======================================

                    const Text(
                      'TranexGo',

                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: AppSizes.fontCaption,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
