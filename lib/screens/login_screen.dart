
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'register_screen.dart';
import 'forgot_password_screen.dart';
import 'welcome_screen.dart';
import 'auth_gate.dart';

class LoginScreen extends StatefulWidget {
  final bool isAdminLogin;

  const LoginScreen({
    super.key,
    this.isAdminLogin = false,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // =====================================================
  // TEMA WARNA ASLI TRANEXGO
  // =====================================================

  static const Color _ink = Color(0xFF172B4D);
  static const Color _muted = Color(0xFF64748B);
  static const Color _purple = Color(0xFF17365D);
  static const Color _border = Color(0xFFE2E8F0);

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // =====================================================
  // NOTIFIKASI
  // =====================================================

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              isError ? const Color(0xFFB83250) : _ink,
          duration: const Duration(seconds: 5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  // =====================================================
  // PENANGANAN ERROR FIREBASE AUTHENTICATION
  // =====================================================

  String _firebaseErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';

      case 'user-not-found':
        return 'Akun tidak ditemukan. Silakan daftar terlebih dahulu.';

      case 'wrong-password':
        return 'Kata sandi salah. Periksa kembali kata sandi Anda.';

      case 'invalid-credential':
        return 'Email atau kata sandi salah.';

      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan. Hubungi administrator.';

      case 'too-many-requests':
        return 'Terlalu banyak percobaan login. Coba kembali nanti.';

      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda.';

      case 'operation-not-allowed':
        return 'Login Email/Password belum diaktifkan di Firebase.';

      case 'email-not-verified':
        return 'Email Anda belum diverifikasi.';

      case 'channel-error':
        return 'Data login tidak lengkap.';

      case 'user-token-expired':
        return 'Sesi login berakhir. Silakan masuk kembali.';

      default:
        return 'Login gagal (${e.code}). '
            '${e.message ?? 'Silakan coba kembali.'}';
    }
  }

  // =====================================================
  // PENANGANAN ERROR FIRESTORE
  // =====================================================

  String _firestoreErrorMessage(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Akses profil akun ditolak. '
            'Periksa Firestore Rules dan role pengguna.';

      case 'unavailable':
        return 'Server Firebase tidak dapat diakses. '
            'Periksa koneksi internet.';

      case 'not-found':
        return 'Data profil pengguna tidak ditemukan.';

      default:
        return 'Gagal membaca data akun (${e.code}). '
            '${e.message ?? ''}';
    }
  }

  // =====================================================
  // MEMBATALKAN SESI LOGIN YANG TIDAK VALID
  // =====================================================

  Future<void> _rejectLogin(String message) async {
    await _auth.signOut();

    if (!mounted) return;

    _showMessage(
      message,
      isError: true,
    );
  }

  // =====================================================
  // SINKRONISASI INFORMASI AKUN KE FIRESTORE
  // =====================================================

  Future<void> _syncAccount(User user) async {
    try {
      final token = await user.getIdTokenResult(true);

      final authTime = token.claims?['auth_time'];

      final updates = <String, dynamic>{
        'email': user.email ?? '',
        'emailVerified': token.claims?['email_verified'] == true,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Mengambil waktu autentikasi dari token Firebase.
      // Bukan dari waktu perangkat pengguna.
      if (authTime is num) {
        updates['lastLoginAt'] =
            Timestamp.fromMillisecondsSinceEpoch(
          authTime.toInt() * 1000,
        );
      }

      await _db
          .collection('users')
          .doc(user.uid)
          .update(updates);

      debugPrint(
        'TranexGo: sinkronisasi informasi akun berhasil.',
      );
    } catch (e) {
      // Kegagalan sinkronisasi data tambahan
      // tidak menghalangi proses login yang sudah valid.
      debugPrint(
        'TranexGo: sinkronisasi akun gagal: $e',
      );
    }
  }

  // =====================================================
  // FUNGSI LOGIN ADMIN DAN PELANGGAN
  // =====================================================

  Future<void> _login() async {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    if (_formKey.currentState?.validate() != true) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    String? signedInUid;

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // -------------------------------------------------
      // 1. LOGIN FIREBASE AUTHENTICATION
      // -------------------------------------------------

      final credential =
          await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        _showMessage(
          'Login belum berhasil. Silakan coba kembali.',
          isError: true,
        );

        return;
      }

      signedInUid = user.uid;

      debugPrint(
        'TranexGo: autentikasi berhasil.',
      );

      debugPrint(
        'TranexGo: UID = ${user.uid}',
      );

      // Memperbarui token autentikasi.
      await user.getIdToken(true);

      // -------------------------------------------------
      // 2. MEMBACA PROFIL DARI FIRESTORE
      // -------------------------------------------------

      final profileRef = _db.collection('users').doc(user.uid);
      var userDoc = await profileRef.get(
        const GetOptions(source: Source.server),
      );

      // Pulihkan akun Authentication yang belum memiliki profil.
      // Hanya pelanggan; role admin tetap harus dibuat oleh administrator.
      if (!userDoc.exists) {
        if (widget.isAdminLogin) {
          await _rejectLogin('Profil admin belum tersedia. Hubungi administrator.');
          return;
        }
        final accountEmail = user.email;
        if (accountEmail == null || accountEmail.isEmpty) {
          await _rejectLogin('Email akun tidak tersedia.');
          return;
        }
        final token = await user.getIdTokenResult(true);
        final displayName = (user.displayName ?? '').trim();
        await _db.runTransaction((transaction) async {
          final existing = await transaction.get(profileRef);
          if (!existing.exists) {
            transaction.set(profileRef, {
              'uid': user.uid,
              'email': accountEmail,
              'name': displayName.isNotEmpty ? displayName : accountEmail.split('@').first,
              'role': 'user',
              'accountStatus': 'active',
              'emailVerified': token.claims?['email_verified'] == true,
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
        });
        userDoc = await profileRef.get(const GetOptions(source: Source.server));
      }

      final userData = userDoc.data();

      if (userData == null) {
        await _rejectLogin(
          'Data profil akun tidak tersedia.',
        );

        return;
      }

      // -------------------------------------------------
      // 3. MEMERIKSA ROLE AKUN
      // -------------------------------------------------

      final role = (userData['role'] ?? '')
          .toString();

      debugPrint(
        'TranexGo: role Firestore = $role',
      );

      if (role != 'admin' && role != 'user') {
        await _rejectLogin(
          'Role akun tidak dikenali. '
          'Periksa data akun pada Firebase.',
        );

        return;
      }

      // -------------------------------------------------
      // 4. VALIDASI LOGIN ADMIN
      // -------------------------------------------------

      if (widget.isAdminLogin && role != 'admin') {
        await _rejectLogin(
          'Akun ini bukan administrator. '
          'Gunakan menu Masuk ke Akun untuk pelanggan.',
        );

        return;
      }

      // -------------------------------------------------
      // 5. VALIDASI LOGIN PELANGGAN
      // -------------------------------------------------

      if (!widget.isAdminLogin && role == 'admin') {
        await _rejectLogin(
          'Gunakan menu Masuk Admin untuk akun administrator.',
        );

        return;
      }

      // -------------------------------------------------
      // 6. MEMERIKSA STATUS AKUN
      // -------------------------------------------------

      final accountStatus =
          (userData['accountStatus'] ?? 'active')
              .toString()
              .trim()
              .toLowerCase();

      debugPrint(
        'TranexGo: status akun = $accountStatus',
      );

      // Akun pelanggan yang diblokir tetap dapat login
      // untuk melihat tiket lama.
      // Pemesanan baru dibatasi oleh Firestore Rules.

      // -------------------------------------------------
      // 7. SINKRONISASI EMAIL DAN WAKTU LOGIN
      // -------------------------------------------------

      await _syncAccount(user);

      if (!mounted) return;

      if (_auth.currentUser?.uid != user.uid) {
        _showMessage(
          'Sesi akun berubah. Silakan login kembali.',
          isError: true,
        );

        return;
      }

      // -------------------------------------------------
      // 8. NAVIGASI KE AUTHGATE
      // -------------------------------------------------

      if (role == 'admin') {
        debugPrint(
          'TranexGo: mengarahkan ke Dashboard Admin.',
        );
      } else {
        debugPrint(
          'TranexGo: mengarahkan ke Home Pelanggan.',
        );
      }

      // Menghapus seluruh navigasi lama dan membuat
      // AuthGate baru sebagai halaman utama.
      //
      // AuthGate akan memastikan:
      // role admin -> AdminScreen
      // role user  -> HomeScreen

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const AuthGate(),
        ),
        (route) => false,
      );
    } on FirebaseAuthException catch (e, stackTrace) {
      debugPrint(
        'Firebase Auth Error: ${e.code}',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      if (signedInUid != null &&
          _auth.currentUser?.uid == signedInUid) {
        await _auth.signOut();
      }

      if (!mounted) return;

      _showMessage(
        _firebaseErrorMessage(e),
        isError: true,
      );
    } on FirebaseException catch (e, stackTrace) {
      debugPrint(
        'Firebase Firestore Error: ${e.code}',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      if (signedInUid != null &&
          _auth.currentUser?.uid == signedInUid) {
        await _auth.signOut();
      }

      if (!mounted) return;

      _showMessage(
        _firestoreErrorMessage(e),
        isError: true,
      );
    } catch (e, stackTrace) {
      debugPrint(
        'TranexGo Login Error: $e',
      );

      debugPrintStack(
        stackTrace: stackTrace,
      );

      if (signedInUid != null &&
          _auth.currentUser?.uid == signedInUid) {
        await _auth.signOut();
      }

      if (!mounted) return;

      _showMessage(
        'Terjadi kesalahan saat login: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // =====================================================
  // NAVIGASI LUPA PASSWORD
  // =====================================================

  void _openForgotPassword() {
    if (_isLoading) return;

    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const ForgotPasswordScreen(),
      ),
    );
  }

  // =====================================================
  // NAVIGASI KEMBALI
  // =====================================================

  void _goBack() {
    if (_isLoading) return;

    final nav = Navigator.of(context);

    if (nav.canPop()) {
      nav.popUntil(
        (route) => route.isFirst,
      );
    } else {
      nav.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const WelcomeScreen(),
        ),
      );
    }
  }

  // =====================================================
  // DESAIN INPUT
  // =====================================================

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF94A3B8),
        fontSize: 13,
        fontWeight: FontWeight.w400,
      ),

      prefixIcon: Icon(
        icon,
        color: _muted,
        size: 19,
      ),

      suffixIcon: suffix,

      filled: true,
      fillColor: const Color(0xFFF8FAFC),

      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: _border,
        ),
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: _border,
        ),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: _purple,
          width: 1.4,
        ),
      ),

      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: Color(0xFFD95770),
        ),
      ),

      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(
          color: Color(0xFFD95770),
          width: 1.4,
        ),
      ),
    );
  }

  // =====================================================
  // BACKGROUND ASLI
  // =====================================================

  Widget _backgroundDecoration() {
    return const Positioned.fill(
      child: ColoredBox(
        color: Color(0xFFF8FAFC),
      ),
    );
  }

  // =====================================================
  // KARTU LOGIN
  // =====================================================

  Widget _buildLoginCard() {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.fromLTRB(
        24,
        25,
        24,
        23,
      ),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(18),

        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),

        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17365D)
                .withValues(alpha: 0.08),
            blurRadius: 25,
            offset: const Offset(0, 8),
          ),
        ],
      ),

      child: Form(
        key: _formKey,

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,

          children: [
            // =============================================
            // JUDUL LOGIN
            // =============================================

            Text(
              widget.isAdminLogin
                  ? 'Masuk Admin'
                  : 'Selamat Datang Kembali!',

              style: const TextStyle(
                color: _ink,
                fontSize: 22,
                height: 1.12,
                letterSpacing: -0.6,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              widget.isAdminLogin
                  ? 'Masuk dengan akun administrator TranexGo.'
                  : 'Masuk untuk melanjutkan perjalanan Anda bersama TranexGo.',

              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                height: 1.55,
              ),
            ),

            const SizedBox(height: 23),

            // =============================================
            // INPUT EMAIL
            // =============================================

            const Text(
              'Email',

              style: TextStyle(
                color: _ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 8),

            TextFormField(
              controller: _emailController,

              enabled: !_isLoading,

              keyboardType: TextInputType.emailAddress,

              textInputAction: TextInputAction.next,

              autofillHints: const [
                AutofillHints.username,
              ],

              autocorrect: false,

              style: const TextStyle(
                color: _ink,
                fontSize: 13,
              ),

              decoration: _inputDecoration(
                hint: 'nama@email.com',
                icon: Icons.mail_outline_rounded,
              ),

              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Email wajib diisi.';
                }

                if (!RegExp(
                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                ).hasMatch(value.trim())) {
                  return 'Masukkan format email yang valid.';
                }

                return null;
              },
            ),

            const SizedBox(height: 19),

            // =============================================
            // INPUT PASSWORD
            // =============================================

            const Text(
              'Kata sandi',

              style: TextStyle(
                color: _ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 8),

            TextFormField(
              controller: _passwordController,

              enabled: !_isLoading,

              obscureText: _obscurePassword,

              enableSuggestions: false,

              autocorrect: false,

              textInputAction: TextInputAction.done,

              autofillHints: const [
                AutofillHints.password,
              ],

              onFieldSubmitted: (_) {
                _login();
              },

              style: const TextStyle(
                color: _ink,
                fontSize: 13,
              ),

              decoration: _inputDecoration(
                hint: 'Masukkan kata sandi',

                icon: Icons.lock_outline_rounded,

                suffix: IconButton(
                  tooltip: _obscurePassword
                      ? 'Tampilkan kata sandi'
                      : 'Sembunyikan kata sandi',

                  onPressed: _isLoading
                      ? null
                      : () {
                          setState(() {
                            _obscurePassword =
                                !_obscurePassword;
                          });
                        },

                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,

                    color: _muted,
                    size: 19,
                  ),
                ),
              ),

              validator: (value) {
                if (value == null ||
                    value.isEmpty) {
                  return 'Kata sandi wajib diisi.';
                }

                return null;
              },
            ),

            // =============================================
            // LUPA PASSWORD
            // =============================================

            Align(
              alignment: Alignment.centerRight,

              child: Padding(
                padding: const EdgeInsets.only(
                  top: 8,
                ),

                child: TextButton(
                  onPressed: _isLoading
                      ? null
                      : _openForgotPassword,

                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,

                    minimumSize: const Size(
                      0,
                      26,
                    ),

                    tapTargetSize:
                        MaterialTapTargetSize.shrinkWrap,
                  ),

                  child: const Text(
                    'Lupa kata sandi?',

                    style: TextStyle(
                      color: _purple,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // =============================================
            // TOMBOL LOGIN
            // =============================================

            SizedBox(
              width: double.infinity,
              height: 49,

              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF17365D),

                  borderRadius: BorderRadius.circular(13),

                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF17365D)
                          .withValues(alpha: 0.15),

                      blurRadius: 10,

                      offset: const Offset(
                        0,
                        4,
                      ),
                    ),
                  ],
                ),

                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : _login,

                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,

                    disabledBackgroundColor:
                        Colors.transparent,

                    shadowColor: Colors.transparent,

                    foregroundColor: Colors.white,

                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(13),
                    ),
                  ),

                  child: _isLoading
                      ? const SizedBox(
                          width: 21,
                          height: 21,

                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.2,
                          ),
                        )

                      : const Text(
                          'Masuk',

                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ),

            // =============================================
            // DAFTAR AKUN PELANGGAN
            // Tidak ditampilkan pada login admin.
            // =============================================

            if (!widget.isAdminLogin) ...[
              const SizedBox(height: 19),

              Row(
                children: [
                  const Expanded(
                    child: Divider(
                      color: _border,
                      thickness: 1,
                    ),
                  ),

                  Padding(
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 10,
                    ),

                    child: Text(
                      'Belum punya akun?',

                      style: TextStyle(
                        color: _muted.withValues(
                          alpha: 0.95,
                        ),
                        fontSize: 10,
                      ),
                    ),
                  ),

                  const Expanded(
                    child: Divider(
                      color: _border,
                      thickness: 1,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 17),

              SizedBox(
                width: double.infinity,
                height: 43,

                child: OutlinedButton(
                  onPressed: _isLoading
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  const RegisterScreen(),
                            ),
                          );
                        },

                  style: OutlinedButton.styleFrom(
                    foregroundColor: _purple,

                    side: const BorderSide(
                      color: Color(0xFFBFDBFE),
                      width: 1.2,
                    ),

                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(12),
                    ),
                  ),

                  child: const Text(
                    'Daftar Sekarang',

                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 8),

            // =============================================
            // TOMBOL KEMBALI
            // =============================================

            Center(
              child: TextButton(
                onPressed: _isLoading
                    ? null
                    : _goBack,

                style: TextButton.styleFrom(
                  foregroundColor: _purple,

                  minimumSize: const Size(
                    90,
                    35,
                  ),

                  tapTargetSize:
                      MaterialTapTargetSize.shrinkWrap,
                ),

                child: const Text(
                  'Kembali',

                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // HALAMAN UTAMA LOGIN
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),

      body: Stack(
        children: [
          _backgroundDecoration(),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide =
                    constraints.maxWidth >= 600;

                final maxCardWidth =
                    isWide ? 390.0 : 430.0;

                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 32 : 22,
                      vertical: 24,
                    ),

                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: maxCardWidth,
                      ),

                      child: _buildLoginCard(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
