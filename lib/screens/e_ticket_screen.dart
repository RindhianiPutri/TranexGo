import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'home_screen.dart';

class ETicketScreen extends StatefulWidget {
  final String bookingId;
  final String bookingCode;
  final String qrPayload;
  final String origin;
  final String destination;
  final DateTime travelDate;
  final String departureTime;
  final int passengerCount;
  final List<int> seatNumbers;
  final String contactName;
  final String contactPhone;
  final String contactEmail;
  final int totalAmount;
  final String paymentMethod;

  const ETicketScreen({
    super.key,
    required this.bookingId,
    required this.bookingCode,
    required this.qrPayload,
    required this.origin,
    required this.destination,
    required this.travelDate,
    required this.departureTime,
    required this.passengerCount,
    required this.seatNumbers,
    required this.contactName,
    required this.contactPhone,
    required this.contactEmail,
    required this.totalAmount,
    required this.paymentMethod,
  });

  @override
  State<ETicketScreen> createState() => _ETicketScreenState();
}

class _ETicketScreenState extends State<ETicketScreen> {
  // Tema warna biru-putih TranexGo
  static const Color navy = Color(0xFF17365D);
  static const Color blue = Color(0xFF2878B8);
  static const Color ink = Color(0xFF172B4D);
  static const Color muted = Color(0xFF64748B);
  static const Color border = Color(0xFFE2E8F0);
  static const Color background = Color(0xFFF8FAFC);
  static const Color softBlue = Color(0xFFEFF6FF);

  // Status berhasil tetap menggunakan warna hijau.
  static const Color successBackground = Color(0xFFE8F8EF);
  static const Color successBorder = Color(0xFFB8E8CC);
  static const Color successGreen = Color(0xFF24945A);
  static const Color successText = Color(0xFF176C40);

  String get bookingCode => widget.bookingCode;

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

  void _backToHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const HomeScreen(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('bookings').doc(widget.bookingId).snapshots(),
      builder: (context, snapshot) {
        final d = snapshot.data?.data();
        if (snapshot.hasError || d == null || snapshot.data!.metadata.isFromCache ||
            !['dikonfirmasi','selesai'].contains(d['status']) || d['paymentStatus'] != 'paid' ||
            d['qrPayload'] != widget.qrPayload) {
          return Scaffold(appBar: AppBar(title: const Text('E-Tiket')),
            body: const Center(child: Text('Tiket belum aktif atau tidak dapat diverifikasi.')));
        }
        return _ticket(context, (d['plateNumber'] ?? '-').toString());
      },
    );
  }

  Widget _ticket(BuildContext context, String plateNumber) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
        surfaceTintColor: Colors.white,
        title: const Text(
          'E-Tiket TranexGo',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: ink,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // STATUS PEMESANAN BERHASIL
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 20,
              ),
              decoration: BoxDecoration(
                color: successBackground,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: successBorder,
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: successGreen,
                    size: 54,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Pembayaran Berhasil',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: successText,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 6),
                ],
              ),
            ),

            const SizedBox(height: 20),
            const Text("MIDTRANS SANDBOX — bukan tiket perjalanan yang sah.", textAlign: TextAlign.center),
            const SizedBox(height: 12),
            // KARTU E-TIKET
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: border),
                boxShadow: [
                  BoxShadow(
                    color: navy.withValues(alpha: 0.07),
                    blurRadius: 22,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // HEADER TIKET
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [navy, blue],
                      ),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(22),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.directions_bus_filled_rounded,
                              color: Colors.white,
                              size: 27,
                            ),
                            SizedBox(width: 9),
                            Text(
                              'TranexGo',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Spacer(),
                            Icon(
                              Icons.confirmation_num_outlined,
                              color: Colors.white70,
                              size: 25,
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'KODE PEMESANAN',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        SelectableText(
                          bookingCode,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        // RUTE PERJALANAN
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _routePoint(
                                'ASAL',
                                widget.origin,
                                Icons.trip_origin_rounded,
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.only(top: 17),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                color: blue,
                                size: 25,
                              ),
                            ),
                            Expanded(
                              child: _routePoint(
                                'TUJUAN',
                                widget.destination,
                                Icons.location_on_rounded,
                                alignEnd: true,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 22),
                        const Divider(color: border),
                        const SizedBox(height: 16),

                        // TANGGAL DAN WAKTU
                        Row(
                          children: [
                            Expanded(
                              child: _infoItem(
                                Icons.calendar_month_rounded,
                                'Tanggal',
                                _date(widget.travelDate),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _infoItem(
                                Icons.access_time_rounded,
                                'Keberangkatan',
                                '${widget.departureTime} WIB',
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // PENUMPANG DAN NOMOR KURSI
                        Row(
                          children: [
                            Expanded(
                              child: _infoItem(
                                Icons.people_alt_outlined,
                                'Penumpang',
                                '${widget.passengerCount} orang',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _infoItem(
                                Icons.event_seat_rounded,
                                'Nomor kursi',
                                widget.seatNumbers.join(', '),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 22),
                        const Divider(color: border),
                        const SizedBox(height: 18),

                        _detailRow('Plat bus', plateNumber),
                        const SizedBox(height: 16),
                        // QR E-TIKET
                        const Text(
                          'QR E-TIKET',
                          style: TextStyle(
                            color: ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                          ),
                        ),
                        const SizedBox(height: 15),

                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: border),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: QrImageView(data: widget.qrPayload, size: 180, backgroundColor: Colors.white),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          bookingCode,
                          style: const TextStyle(
                            color: blue,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                          ),
                        ),

                        const SizedBox(height: 22),

                        // DATA PEMESAN
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Data Pemesan',
                            style: TextStyle(
                              color: ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(height: 13),

                        _detailRow('Nama', widget.contactName),
                        _detailRow(
                          'Nomor telepon',
                          widget.contactPhone,
                        ),
                        _detailRow('Email', widget.contactEmail),

                        const SizedBox(height: 18),

                        // INFORMASI PEMBAYARAN
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: softBlue,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: border,
                            ),
                          ),
                          child: Column(
                            children: [
                              _detailRow(
                                'Metode pembayaran',
                                widget.paymentMethod,
                              ),
                              const SizedBox(height: 10),
                              _detailRow(
                                'Total pembayaran',
                                _rupiah(widget.totalAmount),
                                valueColor: navy,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),
                      ],
                    ),
                  ),

                  // FOOTER TIKET
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 13,
                    ),
                    decoration: const BoxDecoration(
                      color: softBlue,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(22),
                      ),
                    ),
                    child: const Text(
                      'Perjalanan Lebih Mudah, Hidup Lebih Dekat',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: navy,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // KEMBALI KE HOME
            SizedBox(
              height: 53,
              child: ElevatedButton.icon(
                onPressed: _backToHome,
                icon: const Icon(Icons.home_rounded),
                label: const Text(
                  'Kembali ke Home',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            const Center(
              child: Text(
                'Terima kasih telah memilih TranexGo',
                style: TextStyle(
                  color: muted,
                  fontSize: 12,
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // INFORMASI ASAL DAN TUJUAN
  Widget _routePoint(
    String label,
    String value,
    IconData icon, {
    bool alignEnd = false,
  }) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: muted,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 7),
        Row(
          mainAxisAlignment:
              alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            if (!alignEnd) Icon(icon, color: blue, size: 17),
            if (!alignEnd) const SizedBox(width: 5),
            Flexible(
              child: Text(
                value,
                textAlign: alignEnd ? TextAlign.end : TextAlign.start,
                style: const TextStyle(
                  color: ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            if (alignEnd) const SizedBox(width: 5),
            if (alignEnd) Icon(icon, color: blue, size: 17),
          ],
        ),
      ],
    );
  }

  // INFORMASI TANGGAL, WAKTU, PENUMPANG, KURSI
  Widget _infoItem(
    IconData icon,
    String label,
    String value,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: blue, size: 17),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: muted,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          value,
          style: const TextStyle(
            color: ink,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  // DETAIL PEMESAN
  Widget _detailRow(
    String label,
    String value, {
    Color valueColor = ink,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value.isEmpty ? '-' : value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: valueColor,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

