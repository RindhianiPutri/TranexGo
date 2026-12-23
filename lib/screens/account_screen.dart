
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'login_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  // =====================================================
  // TEMA WARNA ASLI TRANEXGO
  // =====================================================

  static const Color _navy = Color(0xFF17365D);
  static const Color _blue = Color(0xFF2878B8);
  static const Color _ink = Color(0xFF172B4D);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _softBlue = Color(0xFFEFF6FF);
  static const Color _background = Color(0xFFF8FAFC);

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _loading = false;

  User? get _user => _auth.currentUser;

  late final String? _uid;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>>?
      _profileStream;

  @override
  void initState() {
    super.initState();

    _uid = _user?.uid;

    _profileStream = _uid == null
        ? null
        : _db.collection('users').doc(_uid!).snapshots();
  }

  // =====================================================
  // HELPER DATA PENGGUNA
  // =====================================================

  String _readText(dynamic value) {
    return (value ?? '').toString().trim();
  }

  String _displayName(Map<String, dynamic> data) {
    final firestoreName = _readText(data['name']);

    if (firestoreName.isNotEmpty) {
      return firestoreName;
    }

    final authName = _user?.displayName?.trim() ?? '';

    if (authName.isNotEmpty) {
      return authName;
    }

    final email = _user?.email ?? '';

    if (email.contains('@')) {
      return email.split('@').first;
    }

    return 'Pelanggan';
  }

  String _phoneNumber(Map<String, dynamic> data) {
    final phone = _readText(data['phone']);

    if (phone.isNotEmpty) {
      return phone;
    }

    return _user?.phoneNumber ?? '';
  }

  String _accountStatus(Map<String, dynamic> data) {
    final status = _readText(data['accountStatus']);

    if (status == 'blocked') {
      return 'Diblokir';
    }

    return 'Aktif';
  }

  bool _profileComplete(Map<String, dynamic> data) {
    return _readText(data['name']).isNotEmpty &&
        (_user?.email ?? '').isNotEmpty &&
        _phoneNumber(data).isNotEmpty;
  }

  String _formatDate(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    }

    if (date == null) return 'Belum tercatat';

    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // =====================================================
  // NOTIFIKASI
  // =====================================================

  void _showMessage(
    String message, {
    bool error = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            error ? const Color(0xFFD13F5B) : _navy,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  String _firebaseError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return 'Password yang kamu masukkan salah.';

        case 'invalid-email':
          return 'Format email tidak valid.';

        case 'email-already-in-use':
          return 'Email tersebut sudah digunakan akun lain.';

        case 'requires-recent-login':
          return 'Silakan login kembali untuk melanjutkan.';

        case 'too-many-requests':
          return 'Terlalu banyak percobaan. Coba kembali nanti.';

        case 'network-request-failed':
          return 'Koneksi internet bermasalah.';

        case 'user-disabled':
          return 'Akun kamu telah dinonaktifkan.';

        case 'user-token-expired':
          return 'Sesi login berakhir. Silakan login kembali.';

        case 'operation-not-allowed':
          return 'Operasi belum diizinkan oleh Firebase.';

        default:
          return error.message ?? 'Terjadi kesalahan autentikasi.';
      }
    }

    if (error is FirebaseException) {
      if (error.code == 'permission-denied') {
        return 'Akses ditolak. Periksa Firestore Rules.';
      }

      return error.message ?? 'Terjadi kesalahan Firebase.';
    }

    return error.toString();
  }

  // =====================================================
  // VALIDASI FORM
  // =====================================================

  bool _validEmail(String email) {
    return RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    ).hasMatch(email.trim());
  }

  String _normalizePhone(String phone) {
    return phone.trim().replaceAll(
          RegExp(r'[\s\-()]'),
          '',
        );
  }

  bool _validPhone(String phone) {
    return RegExp(
      r'^(08|\+628|628)[0-9]{8,11}$',
    ).hasMatch(_normalizePhone(phone));
  }

  // =====================================================
  // SIMPAN PROFIL KE FIRESTORE
  // =====================================================

  Future<void> _saveProfile({
    required User user,
    required String name,
    required String phone,
  }) async {
    final reference = _db.collection('users').doc(user.uid);

    await _db.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(reference);

      if (snapshot.exists) {
        transaction.update(reference, {
          'name': name.trim(),
          'phone': _normalizePhone(phone),
          'email': user.email ?? '',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.set(reference, {
          'uid': user.uid,
          'name': name.trim(),
          'email': user.email ?? '',
          'phone': _normalizePhone(phone),
          'role': 'user',
          'accountStatus': 'active',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  // =====================================================
  // EDIT NAMA DAN NOMOR TELEPON
  // =====================================================

  Future<void> _editProfile(
    Map<String, dynamic> data,
  ) async {
    final user = _user;

    if (user == null || _loading) return;

    final formKey = GlobalKey<FormState>();

    String name = _displayName(data);
    String phone = _phoneNumber(data);

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Edit Profil',
            style: TextStyle(
              color: _ink,
              fontWeight: FontWeight.w900,
              fontSize: 21,
            ),
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Perbarui informasi pribadi akun TranexGo kamu.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // NAMA LENGKAP
                    const Text(
                      'Nama Lengkap',
                      style: TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 7),

                    TextFormField(
                      initialValue: name,
                      textCapitalization:
                          TextCapitalization.words,
                      keyboardType: TextInputType.name,
                      decoration: _inputDecoration(
                        hint: 'Masukkan nama lengkap',
                        icon: Icons.person_outline_rounded,
                      ),
                      onChanged: (value) => name = value,
                      validator: (value) {
                        final text = value?.trim() ?? '';

                        if (text.isEmpty) {
                          return 'Nama tidak boleh kosong.';
                        }

                        if (text.length < 2) {
                          return 'Nama minimal 2 karakter.';
                        }

                        if (text.length > 100) {
                          return 'Nama maksimal 100 karakter.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    // NOMOR TELEPON
                    const Text(
                      'Nomor Telepon',
                      style: TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 7),

                    TextFormField(
                      initialValue: phone,
                      keyboardType: TextInputType.phone,
                      decoration: _inputDecoration(
                        hint: 'Contoh: 081234567890',
                        icon: Icons.phone_outlined,
                      ),
                      onChanged: (value) => phone = value,
                      validator: (value) {
                        final text = value?.trim() ?? '';

                        if (text.isEmpty) {
                          return 'Nomor telepon wajib diisi.';
                        }

                        if (!_validPhone(text)) {
                          return 'Nomor telepon tidak valid.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 18),

                    // EMAIL SAAT INI
                    const Text(
                      'Email Akun',
                      style: TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 7),

                    TextFormField(
                      initialValue: user.email ?? '',
                      readOnly: true,
                      decoration: _inputDecoration(
                        hint: 'Email akun',
                        icon: Icons.email_outlined,
                      ).copyWith(
                        suffixIcon: const Icon(
                          Icons.lock_outline_rounded,
                          color: _muted,
                          size: 18,
                        ),
                      ),
                    ),

                    const SizedBox(height: 9),

                    const Text(
                      'Gunakan menu Ganti Email untuk memperbarui '
                      'alamat email akun.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Batal',
                style: TextStyle(color: _muted),
              ),
            ),
            ElevatedButton(
              style: _primaryButton(),
              onPressed: () {
                if (formKey.currentState?.validate() != true) {
                  return;
                }

                Navigator.pop(dialogContext, {
                  'name': name.trim(),
                  'phone': _normalizePhone(phone),
                });
              },
              child: const Text('Simpan Perubahan'),
            ),
          ],
        );
      },
    );

    if (result == null || !mounted) return;

    if (_user?.uid != user.uid) return;

    setState(() => _loading = true);

    bool firestoreSaved = false;

    try {
      await _saveProfile(
        user: user,
        name: result['name']!,
        phone: result['phone']!,
      );

      firestoreSaved = true;

      await user.updateDisplayName(result['name']!);

      _showMessage('Profil berhasil diperbarui.');
    } catch (error) {
      _showMessage(
        firestoreSaved
            ? 'Profil tersimpan, tetapi sinkronisasi nama '
                'Authentication gagal. ${_firebaseError(error)}'
            : 'Gagal memperbarui profil. '
                '${_firebaseError(error)}',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // =====================================================
  // GANTI EMAIL DENGAN VERIFIKASI EMAIL BARU
  // =====================================================

  Future<void> _changeEmail() async {
    final user = _user;

    if (user == null || _loading) return;

    final currentEmail = user.email;

    if (currentEmail == null) {
      _showMessage(
        'Akun ini tidak mempunyai alamat email.',
        error: true,
      );
      return;
    }

    final usesPassword = user.providerData.any(
      (provider) => provider.providerId == 'password',
    );

    if (!usesPassword) {
      _showMessage(
        'Perubahan email ini hanya tersedia untuk akun '
        'yang menggunakan email dan password.',
        error: true,
      );
      return;
    }

    final formKey = GlobalKey<FormState>();

    String newEmail = '';
    String password = '';
    bool obscurePassword = true;

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text(
                'Ganti Email',
                style: TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w900,
                  fontSize: 21,
                ),
              ),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Masukkan alamat email baru dan '
                          'password akun saat ini.',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),

                        const SizedBox(height: 20),

                        const Text(
                          'Email Saat Ini',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: 7),

                        TextFormField(
                          initialValue: currentEmail,
                          readOnly: true,
                          decoration: _inputDecoration(
                            hint: 'Email saat ini',
                            icon: Icons.email_outlined,
                          ),
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'Email Baru',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: 7),

                        TextFormField(
                          keyboardType:
                              TextInputType.emailAddress,
                          autocorrect: false,
                          decoration: _inputDecoration(
                            hint: 'emailbaru@gmail.com',
                            icon: Icons.alternate_email_rounded,
                          ),
                          onChanged: (value) {
                            newEmail = value.trim();
                          },
                          validator: (value) {
                            final email = value?.trim() ?? '';

                            if (email.isEmpty) {
                              return 'Email baru wajib diisi.';
                            }

                            if (!_validEmail(email)) {
                              return 'Format email tidak valid.';
                            }

                            if (email.toLowerCase() ==
                                currentEmail.toLowerCase()) {
                              return 'Email baru harus berbeda.';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          'Password Saat Ini',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: 7),

                        TextFormField(
                          obscureText: obscurePassword,
                          enableSuggestions: false,
                          autocorrect: false,
                          onChanged: (value) {
                            password = value;
                          },
                          decoration: _inputDecoration(
                            hint: 'Masukkan password',
                            icon: Icons.lock_outline_rounded,
                          ).copyWith(
                            suffixIcon: IconButton(
                              onPressed: () {
                                setDialogState(() {
                                  obscurePassword =
                                      !obscurePassword;
                                });
                              },
                              icon: Icon(
                                obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: _muted,
                                size: 20,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (value == null ||
                                value.isEmpty) {
                              return 'Password wajib diisi.';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 18),

                        Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: _softBlue,
                            borderRadius:
                                BorderRadius.circular(12),
                          ),
                          child: const Row(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                color: _blue,
                                size: 20,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Link verifikasi akan dikirim '
                                  'ke email baru. Email akun '
                                  'berubah setelah link tersebut '
                                  'dikonfirmasi.',
                                  style: TextStyle(
                                    color: _navy,
                                    fontSize: 11,
                                    height: 1.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: _muted),
                  ),
                ),
                ElevatedButton(
                  style: _primaryButton(),
                  onPressed: () {
                    if (formKey.currentState?.validate() !=
                        true) {
                      return;
                    }

                    Navigator.pop(dialogContext, {
                      'email': newEmail,
                      'password': password,
                    });
                  },
                  child: const Text('Kirim Verifikasi'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;

    if (_user?.uid != user.uid) return;

    setState(() => _loading = true);

    try {
      final credential = EmailAuthProvider.credential(
        email: currentEmail,
        password: result['password']!,
      );

      // Memastikan identitas pemilik akun.
      await user.reauthenticateWithCredential(credential);

      // Email baru harus diverifikasi sebelum diterapkan.
      await user.verifyBeforeUpdateEmail(
        result['email']!,
      );

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            icon: const Icon(
              Icons.mark_email_read_outlined,
              color: _navy,
              size: 48,
            ),
            title: const Text(
              'Verifikasi Email Baru',
              style: TextStyle(
                color: _ink,
                fontWeight: FontWeight.w900,
              ),
            ),
            content: Text(
              'Link verifikasi telah dikirim ke '
              '${result['email']}.\n\n'
              'Buka email tersebut dan konfirmasi perubahan. '
              'Setelah berhasil, kembali ke halaman Akun '
              'dan tekan Perbarui Status Akun.\n\n'
              'Jika sesi berakhir, login kembali dengan '
              'email baru setelah verifikasi.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _muted,
                fontSize: 13,
                height: 1.6,
              ),
            ),
            actions: [
              ElevatedButton(
                style: _primaryButton(),
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Mengerti'),
              ),
            ],
          );
        },
      );
    } catch (error) {
      _showMessage(
        'Gagal mengganti email. ${_firebaseError(error)}',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // =====================================================
  // VERIFIKASI EMAIL SAAT INI
  // =====================================================

  Future<void> _verifyEmail() async {
    final user = _user;

    if (user == null || _loading) return;

    if (user.emailVerified) {
      _showMessage('Email kamu sudah terverifikasi.');
      return;
    }

    setState(() => _loading = true);

    try {
      await user.sendEmailVerification();

      _showMessage(
        'Link verifikasi dikirim ke ${user.email}. '
        'Silakan periksa kotak masuk email kamu.',
      );
    } catch (error) {
      _showMessage(
        'Gagal mengirim verifikasi. ${_firebaseError(error)}',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // =====================================================
  // REFRESH DAN SINKRONISASI DATA AKUN
  // =====================================================

Future<void> _refreshAccount({
  bool showMessage = true,
}) async {
  final user = _user;

  if (user == null || _loading) return;

  setState(() => _loading = true);

  try {
    // Memperbarui data Firebase Authentication.
    await user.reload();

    final refreshedUser = _auth.currentUser;

    if (refreshedUser == null) {
      _showMessage(
        'Silakan login kembali.',
        error: true,
      );
      return;
    }

    // Pastikan sesi masih milik pengguna yang sama.
    if (refreshedUser.uid != user.uid) return;

    // Perbarui token autentikasi.
    final token = await refreshedUser.getIdTokenResult(true);

    final reference = _db
        .collection('users')
        .doc(refreshedUser.uid);

    // Data yang akan disinkronkan ke Firestore.
    final updates = <String, dynamic>{
      'email': refreshedUser.email ?? '',
      'emailVerified': refreshedUser.emailVerified,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // Mengambil waktu autentikasi dari token Firebase.
    final authTime = token.claims?['auth_time'];

    if (authTime is num) {
      updates['lastLoginAt'] =
          Timestamp.fromMillisecondsSinceEpoch(
        authTime.toInt() * 1000,
      );
    }

    // Menyimpan seluruh perubahan dalam satu transaksi.
    await _db.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(reference);

      if (snapshot.exists) {
        // Memperbarui data akun tanpa menghapus profil lama.
        transaction.update(reference, updates);
      } else {
        // Membuat profil jika belum tersedia di Firestore.
        transaction.set(reference, {
          ...updates,
          'uid': refreshedUser.uid,
          'name': refreshedUser.displayName ?? '',
          'phone': refreshedUser.phoneNumber ?? '',
          'role': 'user',
          'accountStatus': 'active',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });

    if (showMessage) {
      _showMessage(
        'Informasi akun berhasil diperbarui.',
      );
    }
  } catch (error) {
    if (error is FirebaseAuthException &&
        [
          'user-token-expired',
          'invalid-user-token',
          'user-not-found',
        ].contains(error.code)) {
      await _auth.signOut();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );

      return;
    }

    _showMessage(
      'Gagal memperbarui akun. ${_firebaseError(error)}',
      error: true,
    );
  } finally {
    if (mounted) {
      setState(() => _loading = false);
    }
  }
}


  // =====================================================
  // LOGOUT
  // =====================================================

  Future<void> _logout() async {
    if (_loading) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Keluar dari akun?',
            style: TextStyle(
              color: _ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: const Text(
            'Apakah kamu yakin ingin keluar dari TranexGo?',
            style: TextStyle(
              color: _muted,
              height: 1.6,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'Batal',
                style: TextStyle(color: _muted),
              ),
            ),
            ElevatedButton(
              style: _primaryButton(),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _loading = true);

    try {
      await _auth.signOut();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (error) {
      _showMessage(
        'Gagal keluar dari akun. ${_firebaseError(error)}',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // =====================================================
  // KOMPONEN DESAIN
  // =====================================================

  ButtonStyle _primaryButton() {
    return ElevatedButton.styleFrom(
      backgroundColor: _navy,
      foregroundColor: Colors.white,
      elevation: 0,
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 14,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: _muted,
        fontSize: 13,
      ),
      prefixIcon: Icon(
        icon,
        color: _blue,
        size: 20,
      ),
      filled: true,
      fillColor: _background,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 15,
      ),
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
          color: _navy,
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFD13F5B),
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFD13F5B),
          width: 1.4,
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _border),
      boxShadow: [
        BoxShadow(
          color: _navy.withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
      ],
    );
  }

  // =====================================================
  // BARIS INFORMASI AKUN
  // =====================================================

  Widget _accountInfoRow(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Row(
      children: [
        Container(
          width: 37,
          height: 37,
          decoration: BoxDecoration(
            color: _softBlue,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: _blue,
            size: 19,
          ),
        ),
        const SizedBox(width: 11),

        Expanded(
          flex: 4,
          child: Text(
            label,
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
            ),
          ),
        ),

        const SizedBox(width: 10),

        Flexible(
          flex: 5,
          child: Text(
            value,
            textAlign: TextAlign.end,
            softWrap: true,
            style: TextStyle(
              color: valueColor ?? _ink,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  // =====================================================
  // MENU KEAMANAN AKUN
  // =====================================================

  Widget _actionRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 41,
              height: 41,
              decoration: BoxDecoration(
                color: _softBlue,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: _blue,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            const Icon(
              Icons.chevron_right_rounded,
              color: _muted,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // KARTU PROFIL
  // =====================================================

  Widget _profileCard(Map<String, dynamic> data) {
    final name = _displayName(data);
    final email = _user?.email ?? '-';
    final phone = _phoneNumber(data);
    final verified = _user?.emailVerified ?? false;
    final complete = _profileComplete(data);
    final blocked = data['accountStatus'] == 'blocked';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // FOTO PROFIL DAN TOMBOL EDIT
          Row(
            children: [
              Container(
                width: 67,
                height: 67,
                decoration: BoxDecoration(
                  color: _navy,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: 36,
                ),
              ),

              const Spacer(),

              OutlinedButton.icon(
                onPressed:
                    _loading ? null : () => _editProfile(data),
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 17,
                ),
                label: const Text(
                  'Edit Profil',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _navy,
                  side: const BorderSide(color: _border),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 19),

          Text(
            name,
            style: const TextStyle(
              color: _ink,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 7),

          Text(
            email,
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 22),
          const Divider(color: _border),
          const SizedBox(height: 14),

          // INFORMASI PRIBADI
          _accountInfoRow(
            Icons.person_outline_rounded,
            'Nama lengkap',
            name,
          ),

          const SizedBox(height: 16),

          _accountInfoRow(
            Icons.email_outlined,
            'Email',
            email,
          ),

          const SizedBox(height: 16),

          _accountInfoRow(
            Icons.phone_outlined,
            'Nomor telepon',
            phone.isEmpty ? 'Belum diisi' : phone,
            valueColor: phone.isEmpty
                ? const Color(0xFFB45309)
                : _ink,
          ),

          const SizedBox(height: 16),

          _accountInfoRow(
            Icons.verified_user_outlined,
            'Verifikasi email',
            verified
                ? 'Terverifikasi'
                : 'Belum terverifikasi',
            valueColor: verified
                ? const Color(0xFF1E9E5A)
                : const Color(0xFFB45309),
          ),

          const SizedBox(height: 16),

          _accountInfoRow(
            Icons.shield_outlined,
            'Status akun',
            _accountStatus(data),
            valueColor: blocked
                ? const Color(0xFFD13F5B)
                : const Color(0xFF1E9E5A),
          ),

          const SizedBox(height: 16),

          _accountInfoRow(
            Icons.assignment_turned_in_outlined,
            'Kelengkapan profil',
            complete ? 'Lengkap' : 'Belum lengkap',
            valueColor: complete
                ? const Color(0xFF1E9E5A)
                : const Color(0xFFB45309),
          ),

          const SizedBox(height: 16),

          _accountInfoRow(
            Icons.calendar_today_outlined,
            'Tanggal terdaftar',
            _formatDate(
              data['createdAt'] ??
                  _user?.metadata.creationTime,
            ),
          ),

          const SizedBox(height: 16),

          _accountInfoRow(
            Icons.directions_bus_outlined,
            'Layanan',
            'TranexGo',
          ),

          // INFORMASI JIKA AKUN DIBLOKIR
          if (blocked) ...[
            const SizedBox(height: 19),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFDEBEC),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Akun dibatasi',
                    style: TextStyle(
                      color: Color(0xFFD13F5B),
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _readText(data['blockedReason']).isEmpty
                        ? 'Hubungi admin TranexGo untuk '
                            'informasi lebih lanjut.'
                        : _readText(data['blockedReason']),
                    style: const TextStyle(
                      color: Color(0xFFD13F5B),
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Pemesanan baru tidak dapat dilakukan '
                    'selama akun diblokir.',
                    style: TextStyle(
                      color: Color(0xFFD13F5B),
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // PENGINGAT KELENGKAPAN PROFIL
          if (!complete) ...[
            const SizedBox(height: 19),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: _softBlue,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: _blue,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Lengkapi profil dan nomor telepon '
                      'agar informasi akun kamu lebih lengkap.',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => _editProfile(data),
                    child: const Text(
                      'Lengkapi',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 19),

          // SLOGAN TRANEXGO
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _softBlue,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Text(
              'Perjalanan Lebih Mudah, Hidup Lebih Dekat.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // KARTU KEAMANAN AKUN
  // =====================================================

  Widget _securityCard() {
    final verified = _user?.emailVerified ?? false;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Keamanan Akun',
            style: TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Kelola email dan keamanan akun TranexGo kamu.',
            style: TextStyle(
              color: _muted,
              fontSize: 11,
            ),
          ),

          const SizedBox(height: 14),

          _actionRow(
            icon: Icons.mail_outline_rounded,
            title: 'Ganti Email',
            subtitle: 'Perbarui alamat email akun kamu.',
            onTap: _loading ? null : _changeEmail,
          ),

          const Divider(color: _border),

          _actionRow(
            icon: Icons.verified_user_outlined,
            title: 'Verifikasi Email',
            subtitle: verified
                ? 'Email kamu sudah terverifikasi.'
                : 'Kirim link verifikasi ke email kamu.',
            onTap: _loading ? null : _verifyEmail,
          ),

          const Divider(color: _border),

          _actionRow(
            icon: Icons.refresh_rounded,
            title: 'Perbarui Status Akun',
            subtitle:
                'Sinkronkan perubahan email dan verifikasi akun.',
            onTap: _loading ? null : () => _refreshAccount(),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // HALAMAN UTAMA AKUN
  // =====================================================

  @override
  Widget build(BuildContext context) {
    if (_user == null || _profileStream == null) {
      return Container(
        color: _background,
        child: const Center(
          child: Text(
            'Silakan login terlebih dahulu.',
            style: TextStyle(color: _muted),
          ),
        ),
      );
    }

    return Container(
      color: _background,
      child: StreamBuilder<
          DocumentSnapshot<Map<String, dynamic>>>(
        stream: _profileStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: _muted,
                      size: 42,
                    ),
                    const SizedBox(height: 13),
                    Text(
                      'Gagal memuat profil.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 15),
                    OutlinedButton.icon(
                      onPressed: _loading ? null : _logout,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Keluar dari Akun'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: _navy,
              ),
            );
          }

          final data = snapshot.data?.data() ?? {};

          return RefreshIndicator(
            color: _navy,
            onRefresh: () => _refreshAccount(
              showMessage: false,
            ),
            child: SingleChildScrollView(
              key: const ValueKey('account'),
              physics:
                  const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                22,
                18,
                22,
                28,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 500,
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      // JUDUL HALAMAN
                      const Text(
                        'Akun Saya',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),

                      const SizedBox(height: 7),

                      const Text(
                        'Informasi dan pengaturan akun '
                        'TranexGo kamu.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(height: 23),

                      if (_loading) ...[
                        const LinearProgressIndicator(
                          color: _navy,
                          backgroundColor: _softBlue,
                          minHeight: 3,
                        ),
                        const SizedBox(height: 15),
                      ],

                      // KARTU INFORMASI PROFIL
                      _profileCard(data),

                      const SizedBox(height: 20),

                      // KARTU KEAMANAN
                      _securityCard(),

                      const SizedBox(height: 20),

                      // TOMBOL LOGOUT
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed:
                              _loading ? null : _logout,
                          icon: const Icon(
                            Icons.logout_rounded,
                            size: 19,
                          ),
                          label: const Text(
                            'Keluar dari Akun',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _navy,
                            foregroundColor: Colors.white,
                            elevation: 2,
                            shadowColor: _navy.withValues(
                              alpha: 0.15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(13),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      const Center(
                        child: Text(
                          'TranexGo',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
