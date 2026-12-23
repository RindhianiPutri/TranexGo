import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends State<ForgotPasswordScreen> {
  static const Color _ink = Color(0xFF292344);
  static const Color _muted = Color(0xFF817C9D);
  static const Color _purple = Color(0xFF7650E8);
  static const Color _blue = Color(0xFF3997ED);
  static const Color _border = Color(0xFFE7E4F3);

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _isLoading = false;
  bool _emailSent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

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
          duration: const Duration(seconds: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  Future<void> _sendResetEmail() async {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();

      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      if (!mounted) return;

      setState(() => _emailSent = true);

      _showMessage(
        'Permintaan reset kata sandi telah diproses. '
        'Periksa email kamu.',
      );
    } on FirebaseAuthException catch (e) {
      debugPrint('Reset password error: ${e.code}');
      debugPrint('Reset password message: ${e.message}');

      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'invalid-email':
          message = 'Format email tidak valid.';
          break;
        case 'user-not-found':
          message =
              'Akun dengan email tersebut tidak ditemukan. '
              'Periksa kembali alamat email kamu.';
          break;
        case 'too-many-requests':
          message =
              'Terlalu banyak permintaan. Coba kembali nanti.';
          break;
        case 'network-request-failed':
          message =
              'Koneksi internet bermasalah. Periksa jaringan kamu.';
          break;
        case 'operation-not-allowed':
          message =
              'Fitur reset kata sandi belum diaktifkan di Firebase.';
          break;
        default:
          message =
              'Gagal memproses permintaan reset kata sandi. '
              'Silakan coba kembali.';
      }

      _showMessage(message, isError: true);
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Terjadi kesalahan. Silakan coba kembali.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      hintText: 'Masukkan email akun kamu',
      hintStyle: const TextStyle(
        color: Color(0xFFA09CB8),
        fontSize: 13,
      ),
      prefixIcon: const Icon(
        Icons.mail_outline_rounded,
        color: _muted,
        size: 19,
      ),
      filled: true,
      fillColor: const Color(0xFFF9F8FE),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: _border),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F1FF),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: Stack(
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFECE5FF),
                          Color(0xFFF5F1FF),
                          Color(0xFFFFFCFA),
                          Color(0xFFE9F2FF),
                        ],
                        stops: [0.0, 0.38, 0.72, 1.0],
                      ),
                    ),
                    child: SizedBox.expand(),
                  ),
                  Positioned(
                    top: -105,
                    right: -95,
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFB9A4FF)
                            .withValues(alpha: 0.20),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -125,
                    left: -105,
                    child: Container(
                      width: 290,
                      height: 290,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF8BC5F6)
                            .withValues(alpha: 0.19),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 430,
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(
                      24, 25, 24, 23,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(23),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6654A5)
                              .withValues(alpha: 0.09),
                          blurRadius: 36,
                          offset: const Offset(0, 15),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [_purple, _blue],
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              Icons.lock_reset_rounded,
                              color: Colors.white,
                              size: 31,
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'Lupa Kata Sandi?',
                            style: TextStyle(
                              color: _ink,
                              fontSize: 25,
                              height: 1.15,
                              letterSpacing: -0.6,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 11),
                          const Text(
                            'Jangan khawatir! Masukkan alamat email '
                            'yang terhubung dengan akun TranexGo. '
                            'Kami akan mengirimkan tautan untuk '
                            'mengatur ulang kata sandi kamu.',
                            style: TextStyle(
                              color: _muted,
                              fontSize: 12,
                              height: 1.7,
                            ),
                          ),
                          const SizedBox(height: 25),
                          const Text(
                            'Email akun',
                            style: TextStyle(
                              color: _ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [
                              AutofillHints.email,
                            ],
                            onFieldSubmitted: (_) {
                              if (!_isLoading) {
                                _sendResetEmail();
                              }
                            },
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 13,
                            ),
                            decoration: _inputDecoration(),
                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return 'Email wajib diisi.';
                              }

                              if (!RegExp(
                                r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                              ).hasMatch(value.trim())) {
                                return 'Masukkan email yang valid.';
                              }

                              return null;
                            },
                          ),
                          const SizedBox(height: 22),
                          SizedBox(
                            width: double.infinity,
                            height: 49,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    _purple,
                                    Color(0xFF6259F2),
                                    _blue,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: ElevatedButton(
                                onPressed: _isLoading || _emailSent
                                    ? null
                                    : _sendResetEmail,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  disabledBackgroundColor:
                                      Colors.transparent,
                                  foregroundColor: Colors.white,
                                  disabledForegroundColor:
                                      Colors.white70,
                                  shadowColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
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
                                    : Text(
                                        _emailSent
                                            ? 'Email Reset Diproses'
                                            : 'Kirim Email Reset',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          if (_emailSent) ...[
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF8EF),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: const Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.mark_email_read_outlined,
                                    color: Color(0xFF27834D),
                                    size: 21,
                                  ),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Permintaan berhasil diproses. '
                                      'Periksa kotak masuk dan folder '
                                      'spam email kamu untuk tautan reset.',
                                      style: TextStyle(
                                        color: Color(0xFF236B42),
                                        fontSize: 12,
                                        height: 1.6,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: TextButton(
                                onPressed: () {
                                  setState(() {
                                    _emailSent = false;
                                  });
                                },
                                child: const Text(
                                  'Gunakan email lain',
                                  style: TextStyle(
                                    color: _purple,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 15),
                          SizedBox(
                            width: double.infinity,
                            height: 43,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                size: 17,
                              ),
                              label: const Text(
                                'Kembali ke Login',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _purple,
                                side: const BorderSide(
                                  color: Color(0xFFA18BFF),
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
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
          ),
        ],
      ),
    );
  }
}