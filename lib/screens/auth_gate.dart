
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'admin_screen.dart';
import 'home_screen.dart';
import 'welcome_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  static const Color _navy = Color(0xFF17365D);
  static const Color _ink = Color(0xFF172B4D);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _background = Color(0xFFF8FAFC);
  static const Color _softBlue = Color(0xFFEFF6FF);

  // =====================================================
  // TAMPILAN LOADING
  // =====================================================

  Widget _loadingScreen(String message) {
    return Scaffold(
      backgroundColor: _background,

      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            const CircularProgressIndicator(
              color: _navy,
              strokeWidth: 3,
            ),

            const SizedBox(height: 18),

            Text(
              message,

              style: const TextStyle(
                color: _muted,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // TAMPILAN ERROR
  // =====================================================

  Widget _errorScreen({
    required BuildContext context,
    required String title,
    required String message,
  }) {
    return Scaffold(
      backgroundColor: _background,

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 420,
              ),

              child: Container(
                width: double.infinity,

                padding: const EdgeInsets.all(25),

                decoration: BoxDecoration(
                  color: Colors.white,

                  borderRadius: BorderRadius.circular(20),

                  border: Border.all(
                    color: _border,
                  ),
                ),

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Container(
                      width: 65,
                      height: 65,

                      decoration: BoxDecoration(
                        color: _softBlue,

                        borderRadius:
                            BorderRadius.circular(18),
                      ),

                      child: const Icon(
                        Icons.error_outline_rounded,
                        color: _navy,
                        size: 35,
                      ),
                    ),

                    const SizedBox(height: 20),

                    Text(
                      title,

                      textAlign: TextAlign.center,

                      style: const TextStyle(
                        color: _ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      message,

                      textAlign: TextAlign.center,

                      style: const TextStyle(
                        color: _muted,
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      height: 46,

                      child: ElevatedButton.icon(
                        onPressed: () async {
                          try {
                            await FirebaseAuth.instance
                                .signOut();

                            if (!context.mounted) {
                              return;
                            }

                            Navigator.of(context)
                                .pushAndRemoveUntil(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    const AuthGate(),
                              ),
                              (route) => false,
                            );
                          } catch (e) {
                            if (!context.mounted) {
                              return;
                            }

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Gagal keluar: $e',
                                ),
                              ),
                            );
                          }
                        },

                        icon: const Icon(
                          Icons.logout_rounded,
                          size: 18,
                        ),

                        label: const Text(
                          'Kembali ke Login',
                        ),

                        style: ElevatedButton.styleFrom(
                          backgroundColor: _navy,

                          foregroundColor: Colors.white,

                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(12),
                          ),
                        ),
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

  // =====================================================
  // AUTH GATE
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),

      builder: (context, authSnapshot) {
        // -------------------------------------------------
        // 1. MEMERIKSA STATUS AUTENTIKASI
        // -------------------------------------------------

        if (authSnapshot.hasError) {
          return _errorScreen(
            context: context,

            title: 'Gagal memeriksa akun',

            message:
                'Terjadi kesalahan autentikasi.\n'
                '${authSnapshot.error}',
          );
        }

        if (authSnapshot.connectionState ==
            ConnectionState.waiting) {
          return _loadingScreen(
            'Memeriksa status login...',
          );
        }

        final user = authSnapshot.data;

        // -------------------------------------------------
        // 2. BELUM LOGIN
        // -------------------------------------------------

        if (user == null) {
          return const WelcomeScreen();
        }

        // -------------------------------------------------
        // 3. MEMBACA PROFIL PENGGUNA
        // -------------------------------------------------

        return StreamBuilder<
            DocumentSnapshot<Map<String, dynamic>>>(

          key: ValueKey(user.uid),

          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(
                includeMetadataChanges: true,
              ),

          builder: (context, roleSnapshot) {
            // ---------------------------------------------
            // ERROR PEMBACAAN FIRESTORE
            // ---------------------------------------------

            if (roleSnapshot.hasError) {
              debugPrint(
                'TranexGo AuthGate Error: '
                '${roleSnapshot.error}',
              );

              return _errorScreen(
                context: context,

                title: 'Gagal membaca profil akun',

                message:
                    'Data role pengguna tidak dapat dibaca. '
                    'Periksa koneksi internet, '
                    'Firestore Rules, dan dokumen users.\n\n'
                    '${roleSnapshot.error}',
              );
            }

            // ---------------------------------------------
            // LOADING PROFIL
            // ---------------------------------------------

            if (!roleSnapshot.hasData) {
              return _loadingScreen(
                'Memeriksa hak akses akun...',
              );
            }

            final document = roleSnapshot.data!;

            // Tunggu konfirmasi server agar role lama
            // dari cache tidak menjadi dasar navigasi.
            if (document.metadata.isFromCache ||
                document.metadata.hasPendingWrites) {
              return _loadingScreen(
                'Memvalidasi hak akses akun...',
              );
            }

            // ---------------------------------------------
            // DOKUMEN PENGGUNA TIDAK TERSEDIA
            // ---------------------------------------------

            if (!document.exists) {
              return _errorScreen(
                context: context,

                title: 'Profil belum tersedia',

                message:
                    'Akun berhasil diautentikasi, '
                    'tetapi profil belum tersedia '
                    'pada collection users di Firestore. Kembali ke Login, '
                    'lalu masuk melalui menu pelanggan untuk memulihkan profil.\n\n'
                    'UID: ${user.uid}',
              );
            }

            final data = document.data();

            if (data == null) {
              return _errorScreen(
                context: context,

                title: 'Data akun tidak tersedia',

                message:
                    'Informasi profil pengguna '
                    'tidak dapat ditemukan.',
              );
            }

            // ---------------------------------------------
            // MEMBACA ROLE
            // ---------------------------------------------

            final role = (data['role'] ?? '')
                .toString();

            debugPrint(
              'TranexGo AuthGate: '
              'UID=${user.uid}, role=$role',
            );

            // ---------------------------------------------
            // 4. LOGIN ADMIN
            // ---------------------------------------------

            if (role == 'admin') {
              return const AdminScreen();
            }

            // ---------------------------------------------
            // 5. LOGIN PELANGGAN
            // ---------------------------------------------

            if (role == 'user') {
              return const HomeScreen();
            }

            // ---------------------------------------------
            // 6. ROLE TIDAK VALID
            // ---------------------------------------------

            return _errorScreen(
              context: context,

              title: 'Hak akses tidak dikenali',

              message:
                  'Role akun "$role" tidak valid. '
                  'Role harus bernilai admin atau user. '
                  'Silakan hubungi administrator.',
            );
          },
        );
      },
    );
  }
}
