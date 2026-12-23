import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'seat_selection_screen.dart';

class PassengerDetailsScreen extends StatefulWidget {
  final String origin;
  final String destination;
  final DateTime travelDate;
  final String departureTime;
  final int ticketPrice;
  final int passengerCount;

  const PassengerDetailsScreen({
    super.key,
    required this.origin,
    required this.destination,
    required this.travelDate,
    required this.departureTime,
    required this.ticketPrice,
    required this.passengerCount,
  });

  @override
  State<PassengerDetailsScreen> createState() => _PassengerDetailsScreenState();
}

class _PassengerDetailsScreenState extends State<PassengerDetailsScreen> {
  // Tema navy-biru TranexGo
  static const purple = Color(0xFF17365D);
  static const blue = Color(0xFF2878B8);
  static const ink = Color(0xFF172B4D);
  static const muted = Color(0xFF64748B);
  static const border = Color(0xFFE2E8F0);
  static const softBlue = Color(0xFFEFF6FF);

  final _formKey = GlobalKey<FormState>();

  final _bookerName = TextEditingController();
  final _bookerPhone = TextEditingController();
  final _bookerEmail = TextEditingController();

  late final List<TextEditingController> _names;
  late final List<TextEditingController> _phones;
  late final List<TextEditingController> _emails;

  bool _bookerIsPassenger = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _bookerEmail.text = FirebaseAuth.instance.currentUser?.email ?? '';

    _names = List.generate(
      widget.passengerCount,
      (_) => TextEditingController(),
    );
    _phones = List.generate(
      widget.passengerCount,
      (_) => TextEditingController(),
    );
    _emails = List.generate(
      widget.passengerCount,
      (_) => TextEditingController(),
    );
  }

  @override
  void dispose() {
    _bookerName.dispose();
    _bookerPhone.dispose();
    _bookerEmail.dispose();

    for (final controller in [..._names, ..._phones, ..._emails]) {
      controller.dispose();
    }

    super.dispose();
  }

  String _rupiah(int value) {
    final s = value.toString();
    final out = StringBuffer();

    for (int i = 0; i < s.length; i++) {
      out.write(s[i]);
      if ((s.length - i - 1) % 3 == 0 && i != s.length - 1) {
        out.write('.');
      }
    }

    return 'Rp$out';
  }

  String _date(DateTime d) {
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

    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  String _dateForDatabase(DateTime d) {
    final date = DateTime(d.year, d.month, d.day);
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '${date.year}-$month-$day';
  }

  void _syncBooker() {
    if (_names.isEmpty) return;

    if (_bookerIsPassenger) {
      _names[0].text = _bookerName.text;
      _phones[0].text = _bookerPhone.text;
      _emails[0].text = _bookerEmail.text;
    }
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
    bool enabled = true,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboard,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: muted),
        prefixIcon: Icon(icon, color: blue),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: purple, width: 1.5),
        ),
      ),
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Bagian ini wajib diisi.';
    }
    return null;
  }

  String? _validPhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');

    if (digits.length < 9 || digits.length > 15) {
      return 'Masukkan nomor telepon yang valid.';
    }

    return null;
  }

  String? _validEmail(String? value) {
    final email = (value ?? '').trim();

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Masukkan alamat email yang valid.';
    }

    return null;
  }

  Future<void> _saveAndContinue() async {
    if (_isSaving) return;

    _syncBooker();

    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan login terlebih dahulu untuk memesan tiket.'),
        ),
      );
      return;
    }

    if (widget.passengerCount < 1 || widget.passengerCount > 18 || _names.length != widget.passengerCount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jumlah data penumpang tidak valid.'),
        ),
      );
      return;
    }

    if (widget.origin == widget.destination || widget.ticketPrice <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data perjalanan atau tarif tiket tidak valid.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Checkout backend mensyaratkan akun dengan email terverifikasi.
      // Periksa sebelum membuat dokumen draft baru.
      await user.reload();
      final refreshed = FirebaseAuth.instance.currentUser;
      if (!mounted) return;
      if (refreshed == null || refreshed.uid != user.uid) {
        throw StateError('Sesi berubah. Silakan login kembali.');
      }
      final token = await refreshed.getIdTokenResult(true);
      if (!mounted) return;
      if (token.claims?['email_verified'] != true) {
        final resend = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Verifikasi email terlebih dahulu'),
            content: const Text('Buka tautan verifikasi dari Firebase di email Anda. Setelah itu kembali dan tekan Lanjut Pilih Kursi. Anda juga bisa mengirim ulang email verifikasi.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Tutup')),
              TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Kirim ulang email')),
            ],
          ),
        );
        if (resend == true) {
          await refreshed.sendEmailVerification();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Email verifikasi dikirim. Periksa Inbox atau Spam.'),
          ));
        }
        return;
      }
      if (_bookerEmail.text.trim().toLowerCase() !=
          (refreshed.email ?? '').toLowerCase()) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Email pemesan harus sama dengan email akun login.'),
        ));
        return;
      }
      _syncBooker();
      final passengers = List.generate(widget.passengerCount, (i) {
        return <String, dynamic>{
          'name': _names[i].text.trim(),
          'phone': _phones[i].text.trim(),
          'email': _emails[i].text.trim(),
        };
      });

      final bookingRef =
          FirebaseFirestore.instance.collection('bookings').doc();

      final bookingCode = 'TRX-${bookingRef.id.substring(0, 8).toUpperCase()}';

      final totalFare = widget.ticketPrice * widget.passengerCount;

      await bookingRef.set({
        'userId': user.uid,
        'userEmail': user.email,
        'bookingCode': bookingCode,
        'booker': {
          'name': _bookerName.text.trim(),
          'phone': _bookerPhone.text.trim(),
          'email': _bookerEmail.text.trim(),
          'isPassenger': _bookerIsPassenger,
        },
        'passengers': passengers,
        'origin': widget.origin,
        'destination': widget.destination,
        'travelDate': _dateForDatabase(widget.travelDate),
        'departureTime': widget.departureTime,
        'passengerCount': widget.passengerCount,
        'ticketPrice': widget.ticketPrice,
        'totalFare': totalFare,
        'selectedSeats': <int>[],
        'status': 'menunggu_pemilihan_kursi',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SeatSelectionScreen(
            bookingId: bookingRef.id,
            origin: widget.origin,
            destination: widget.destination,
            travelDate: widget.travelDate,
            departureTime: widget.departureTime,
            ticketPrice: widget.ticketPrice,
            passengerCount: widget.passengerCount,
            contactName: _bookerName.text.trim(),
            contactPhone: _bookerPhone.text.trim(),
            contactEmail: _bookerEmail.text.trim(),
            passengerNames: _names.map((c) => c.text.trim()).toList(),
            passengerPhones: _phones.map((c) => c.text.trim()).toList(),
            passengerEmails: _emails.map((c) => c.text.trim()).toList(),
          ),
        ),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menyimpan data ke Firebase: ${e.message ?? e.code}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Terjadi kesalahan: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Data Pemesan'),
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _tripCard(),
              const SizedBox(height: 18),
              _section(
                title: 'Detail Pemesan',
                subtitle: 'Masukkan kontak yang dapat dihubungi.',
                child: Column(
                  children: [
                    _field(
                      controller: _bookerName,
                      label: 'Nama lengkap pemesan',
                      icon: Icons.person_outline,
                      validator: _required,
                      enabled: true,
                    ),
                    const SizedBox(height: 13),
                    _field(
                      controller: _bookerPhone,
                      label: 'Nomor telepon pemesan',
                      icon: Icons.phone_outlined,
                      keyboard: TextInputType.phone,
                      validator: _validPhone,
                      enabled: true,
                    ),
                    const SizedBox(height: 13),
                    _field(
                      controller: _bookerEmail,
                      label: 'Email pemesan',
                      icon: Icons.email_outlined,
                      keyboard: TextInputType.emailAddress,
                      validator: _validEmail,
                      enabled: true,
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      value: _bookerIsPassenger,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      activeColor: purple,
                      title: const Text(
                        'Pemesan juga merupakan penumpang',
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: const Text(
                        'Data pemesan akan digunakan untuk penumpang pertama.',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                      onChanged: (value) {
                        setState(() {
                          _bookerIsPassenger = value ?? false;
                          _syncBooker();
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _section(
                title: 'Detail Penumpang',
                subtitle: 'Lengkapi kontak untuk setiap penumpang.',
                child: Column(
                  children: List.generate(widget.passengerCount, (i) {
                    final isBooker = _bookerIsPassenger && i == 0;

                    return Container(
                      margin: EdgeInsets.only(
                        bottom: i == widget.passengerCount - 1 ? 0 : 20,
                      ),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Penumpang ${i + 1}',
                                  style: const TextStyle(
                                    color: ink,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              if (isBooker)
                                const Chip(
                                  label: Text(
                                    'Pemesan',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: purple,
                                    ),
                                  ),
                                  backgroundColor: softBlue,
                                  visualDensity: VisualDensity.compact,
                                  side: BorderSide.none,
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _field(
                            controller: _names[i],
                            label: 'Nama lengkap',
                            icon: Icons.person_outline,
                            validator: _required,
                            enabled: !isBooker,
                          ),
                          const SizedBox(height: 12),
                          _field(
                            controller: _phones[i],
                            label: 'Nomor telepon',
                            icon: Icons.phone_outlined,
                            keyboard: TextInputType.phone,
                            validator: _validPhone,
                            enabled: !isBooker,
                          ),
                          const SizedBox(height: 12),
                          _field(
                            controller: _emails[i],
                            label: 'Email',
                            icon: Icons.email_outlined,
                            keyboard: TextInputType.emailAddress,
                            validator: _validEmail,
                            enabled: !isBooker,
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: purple,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: purple.withValues(alpha: 0.6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: _isSaving ? null : _saveAndContinue,
                  child: _isSaving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text(
                          'Lanjut Pilih Kursi',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tripCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF17365D),
            Color(0xFF2878B8),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DETAIL PERJALANAN',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${widget.origin} → ${widget.destination}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${_date(widget.travelDate)} • ${widget.departureTime} WIB',
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.passengerCount} penumpang • '
            '${_rupiah(widget.ticketPrice)} per orang',
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _section({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: ink,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}
