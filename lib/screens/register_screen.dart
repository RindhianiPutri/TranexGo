import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'login_screen.dart';
import 'auth_gate.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const Color _purple = Color(0xFF17365D);
  static const Color _blue = Color(0xFF2878B8);
  static const Color _ink = Color(0xFF172B4D);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _busy = false;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _agree = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _ink,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  Future<void> _register() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (!_agree) {
      _showMessage(
        'Silakan setujui ketentuan penggunaan dan kebijakan privasi.',
      );
      return;
    }

    setState(() => _busy = true);

    String? createdUid;
    bool profileSaved = false;
    final name = _nameController.text.trim();

    try {
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final newUser = credential.user;
      if (newUser == null) {
        throw StateError('Akun belum tersedia.');
      }
      createdUid = newUser.uid;
      await newUser.updateDisplayName(name);
      await newUser.getIdToken(true);
      final db = FirebaseFirestore.instance;
      final ref = db.collection('users').doc(newUser.uid);

      // Jangan menimpa profil yang sudah ada, termasuk role dan status akun.
      await db.runTransaction((transaction) async {
        final existing = await transaction.get(ref);
        if (!existing.exists) {
          transaction.set(ref, {
            'uid': newUser.uid,
            'email': newUser.email,
            'name': name,
            'role': 'user',
            'accountStatus': 'active',
            'emailVerified': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      });
      final saved = await ref.get(const GetOptions(source: Source.server));
      if (!saved.exists || saved.data()?['role'] != 'user') {
        throw StateError('Profil pelanggan belum tersimpan.');
      }
      profileSaved = true;

      // Kegagalan email verifikasi tidak menghapus akun yang sudah tersimpan.
      String message = 'Akun berhasil dibuat. Verifikasi email sebelum memesan.';
      if (!newUser.emailVerified) {
        try {
          await newUser.sendEmailVerification();
          message = 'Akun berhasil dibuat. Periksa email untuk verifikasi.';
        } on FirebaseAuthException catch (e) {
          debugPrint('Verifikasi email gagal: ${e.code}');
          message = 'Akun berhasil dibuat. Kirim ulang verifikasi di menu Akun.';
        }
      }
      if (!mounted) return;
      _showMessage(message);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const AuthGate()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = 'Email ini sudah terdaftar. Silakan masuk.';
          break;
        case 'invalid-email':
          message = 'Format email tidak valid.';
          break;
        case 'weak-password':
          message = 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
          break;
        case 'operation-not-allowed':
          message = 'Aktifkan metode Email/Password di Firebase Console.';
          break;
        case 'network-request-failed':
          message = 'Koneksi internet bermasalah. Silakan coba kembali.';
          break;
        case 'too-many-requests':
          message = 'Terlalu banyak percobaan. Silakan coba lagi nanti.';
          break;
        default:
          message = 'Registrasi gagal. Silakan coba kembali.';
      }

      if (!profileSaved && createdUid != null &&
          FirebaseAuth.instance.currentUser?.uid == createdUid) {
        await FirebaseAuth.instance.signOut();
      }
      _showMessage(createdUid != null && !profileSaved
          ? 'Akun Authentication sudah dibuat. Masuk dengan email yang sama untuk melengkapi profil. (${e.code})'
          : message);
    } on FirebaseException catch (e) {
      if (!profileSaved && createdUid != null &&
          FirebaseAuth.instance.currentUser?.uid == createdUid) {
        await FirebaseAuth.instance.signOut();
      }
      debugPrint('Penyimpanan profil gagal: ${e.code}');
      _showMessage('Profil belum tersimpan (${e.code}). '
          'Silakan masuk dengan email yang sama untuk mencoba lagi.');
    } catch (e) {
      if (!profileSaved && createdUid != null &&
          FirebaseAuth.instance.currentUser?.uid == createdUid) {
        await FirebaseAuth.instance.signOut();
      }
      _showMessage('Registrasi belum selesai: $e');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFF94A3B8),
        fontSize: 12,
      ),
      prefixIcon: Icon(
        icon,
        color: _muted,
        size: 19,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 13,
      ),
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: _blue,
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD95770)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFD95770),
          width: 1.3,
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: const TextStyle(
          color: _ink,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildRegisterButton() {
    return SizedBox(
      width: double.infinity,
      height: 45,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [_purple, _blue],
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: _purple.withValues(alpha: 0.12),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _busy ? null : _register,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _busy
              ? const SizedBox(
                  width: 21,
                  height: 21,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Buat Akun',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildBackground() {
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFF8FAFC),
                    Color(0xFFF8FAFC),
                    Color(0xFFFFFFFF),
                    Color(0xFFEFF6FF),
                  ],
                  stops: [0.0, 0.38, 0.72, 1.0],
                ),
              ),
              child: SizedBox.expand(),
            ),
            Positioned(
              top: -100,
              right: -90,
              child: Container(
                width: 245,
                height: 245,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2878B8).withValues(alpha: 0.19),
                ),
              ),
            ),
            Positioned(
              bottom: -120,
              left: -100,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFDBEAFE).withValues(alpha: 0.18),
                ),
              ),
            ),
            Positioned(
              top: 115,
              left: -85,
              child: Transform.rotate(
                angle: -0.35,
                child: Container(
                  width: 180,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.23),
                    borderRadius: BorderRadius.circular(50),
                  ),
                ),
              ),
            ),
            Positioned(
              right: -50,
              bottom: 120,
              child: Transform.rotate(
                angle: -0.5,
                child: Container(
                  width: 165,
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFFBFDBFE).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(50),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegisterCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(23, 22, 23, 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.9),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17365D).withValues(alpha: 0.09),
            blurRadius: 32,
            offset: const Offset(0, 13),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Buat akun baru',
              style: TextStyle(
                fontSize: 23,
                height: 1.2,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: _ink,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Lengkapi data berikut untuk mulai memesan perjalanan.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.5,
                color: _muted,
              ),
            ),
            const SizedBox(height: 19),
            _buildLabel('Nama lengkap'),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              style: const TextStyle(
                color: _ink,
                fontSize: 12,
              ),
              decoration: _inputDecoration(
                hint: 'Masukkan nama lengkap',
                icon: Icons.person_outline_rounded,
              ),
              validator: (value) {
                final name = (value ?? '').trim();

                if (name.isEmpty) {
                  return 'Nama lengkap wajib diisi.';
                }

                if (name.length < 2) {
                  return 'Nama minimal 2 karakter.';
                }

                return null;
              },
            ),
            const SizedBox(height: 13),
            _buildLabel('Alamat email'),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              style: const TextStyle(
                color: _ink,
                fontSize: 12,
              ),
              decoration: _inputDecoration(
                hint: 'nama@email.com',
                icon: Icons.mail_outline_rounded,
              ),
              validator: (value) {
                final email = (value ?? '').trim();

                if (email.isEmpty) {
                  return 'Email wajib diisi.';
                }

                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                  return 'Masukkan alamat email yang valid.';
                }

                return null;
              },
            ),
            const SizedBox(height: 13),
            _buildLabel('Kata sandi'),
            TextFormField(
              controller: _passwordController,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              enableSuggestions: false,
              autocorrect: false,
              style: const TextStyle(
                color: _ink,
                fontSize: 12,
              ),
              decoration: _inputDecoration(
                hint: 'Minimal 6 karakter',
                icon: Icons.lock_outline_rounded,
                suffixIcon: IconButton(
                  tooltip: _hidePassword
                      ? 'Tampilkan kata sandi'
                      : 'Sembunyikan kata sandi',
                  onPressed: () {
                    setState(() {
                      _hidePassword = !_hidePassword;
                    });
                  },
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: _muted,
                    size: 18,
                  ),
                ),
              ),
              validator: (value) {
                if ((value ?? '').length < 6) {
                  return 'Kata sandi minimal 6 karakter.';
                }

                return null;
              },
            ),
            const SizedBox(height: 13),
            _buildLabel('Konfirmasi kata sandi'),
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: _hideConfirmPassword,
              textInputAction: TextInputAction.done,
              enableSuggestions: false,
              autocorrect: false,
              style: const TextStyle(
                color: _ink,
                fontSize: 12,
              ),
              onFieldSubmitted: (_) {
                if (!_busy) _register();
              },
              decoration: _inputDecoration(
                hint: 'Masukkan ulang kata sandi',
                icon: Icons.verified_user_outlined,
                suffixIcon: IconButton(
                  tooltip: _hideConfirmPassword
                      ? 'Tampilkan kata sandi'
                      : 'Sembunyikan kata sandi',
                  onPressed: () {
                    setState(() {
                      _hideConfirmPassword = !_hideConfirmPassword;
                    });
                  },
                  icon: Icon(
                    _hideConfirmPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: _muted,
                    size: 18,
                  ),
                ),
              ),
              validator: (value) {
                if ((value ?? '').isEmpty) {
                  return 'Konfirmasi kata sandi wajib diisi.';
                }

                if (value != _passwordController.text) {
                  return 'Kata sandi tidak sama.';
                }

                return null;
              },
            ),
            const SizedBox(height: 9),
            CheckboxListTile(
              value: _agree,
              onChanged: _busy
                  ? null
                  : (value) {
                      setState(() {
                        _agree = value ?? false;
                      });
                    },
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: _blue,
              dense: true,
              visualDensity: VisualDensity.compact,
              checkboxShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              title: const Text(
                'Saya menyetujui ketentuan penggunaan dan kebijakan privasi TranexGo.',
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.4,
                  color: _muted,
                ),
              ),
            ),
            const SizedBox(height: 11),
            _buildRegisterButton(),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Divider(color: _border, thickness: 1),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'SUDAH PUNYA AKUN?',
                    style: TextStyle(
                      color: _muted.withValues(alpha: 0.95),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const Expanded(
                  child: Divider(color: _border, thickness: 1),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 41,
              child: OutlinedButton(
                onPressed: _busy
                    ? null
                    : () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(
                            builder: (_) => const LoginScreen(),
                          ),
                        );
                      },
                style: OutlinedButton.styleFrom(
                  foregroundColor: _purple,
                  side: const BorderSide(
                    color: Color(0xFF2878B8),
                    width: 1.1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: const Text(
                  'Masuk ke Akun',
                  style: TextStyle(
                    fontSize: 11.5,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 600;

                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 32 : 20,
                      vertical: 18,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 405,
                      ),
                      child: _buildRegisterCard(),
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
