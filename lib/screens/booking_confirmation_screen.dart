import 'package:flutter/material.dart';
import 'payment_screen.dart';

class BookingConfirmationScreen extends StatelessWidget {
  final String bookingId;
  final String origin;
  final String destination;
  final DateTime travelDate;
  final String departureTime;
  final int ticketPrice;
  final int passengerCount;
  final List<int> seatNumbers;

  final String contactName;
  final String contactPhone;
  final String contactEmail;
  final List<String> passengerNames;
  final List<String> passengerPhones;
  final List<String> passengerEmails;

  const BookingConfirmationScreen({
    super.key,
    required this.bookingId,
    required this.origin,
    required this.destination,
    required this.travelDate,
    required this.departureTime,
    required this.ticketPrice,
    required this.passengerCount,
    required this.seatNumbers,
    required this.contactName,
    required this.contactPhone,
    required this.contactEmail,
    required this.passengerNames,
    required this.passengerPhones,
    required this.passengerEmails,
  });

  static const int serviceFeePerPassenger = 2000;

  // Tema warna TranexGo
  static const Color navy = Color(0xFF17365D);
  static const Color blue = Color(0xFF2878B8);
  static const Color ink = Color(0xFF172B4D);
  static const Color muted = Color(0xFF64748B);
  static const Color border = Color(0xFFE2E8F0);
  static const Color background = Color(0xFFF8FAFC);
  static const Color softBlue = Color(0xFFEFF6FF);

  int get subtotal => ticketPrice * passengerCount;
  int get serviceFee => serviceFeePerPassenger * passengerCount;
  int get total => subtotal + serviceFee;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Ringkasan Pesanan',
          style: TextStyle(
            color: ink,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
        surfaceTintColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // Ringkasan perjalanan
            Container(
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [navy, blue],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: navy.withValues(alpha: 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.confirmation_num_outlined,
                    color: Colors.white,
                    size: 30,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Ringkasan perjalanan',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$origin → $destination',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_date(travelDate)} • $departureTime WIB',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$passengerCount penumpang • '
                    'Kursi ${seatNumbers.join(', ')}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Detail pemesan
            _card(
              'Detail pemesan',
              [
                _row('Nama', contactName),
                _row('Nomor telepon', contactPhone),
                _row('Email', contactEmail),
              ],
            ),

            const SizedBox(height: 16),

            // Detail penumpang
            _card(
              'Detail penumpang',
              List.generate(passengerCount, (i) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Penumpang ${i + 1} • Kursi ${seatNumbers[i]}',
                      style: const TextStyle(
                        color: blue,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _row('Nama', passengerNames[i]),
                    _row('Nomor telepon', passengerPhones[i]),
                    _row('Email', passengerEmails[i]),
                    if (i != passengerCount - 1)
                      const Divider(
                        height: 22,
                        color: border,
                      ),
                  ],
                );
              }),
            ),

            const SizedBox(height: 16),

            // Rincian tarif
            _card(
              'Rincian tarif',
              [
                _row(
                  'Tiket ($passengerCount × ${_rupiah(ticketPrice)})',
                  _rupiah(subtotal),
                ),
                _row(
                  'Biaya layanan '
                  '($passengerCount × '
                  '${_rupiah(serviceFeePerPassenger)})',
                  _rupiah(serviceFee),
                ),
                const Divider(
                  height: 20,
                  color: border,
                ),
                _row(
                  'Total pembayaran',
                  _rupiah(total),
                  bold: true,
                ),
              ],
            ),

            const SizedBox(height: 22),

            // Tombol pembayaran
            SizedBox(
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PaymentScreen(
            bookingId: bookingId,
                        origin: origin,
                        destination: destination,
                        travelDate: travelDate,
                        departureTime: departureTime,
                        passengerCount: passengerCount,
                        seatNumbers: seatNumbers,
                        contactName: contactName,
                        contactPhone: contactPhone,
                        contactEmail: contactEmail,
                        totalAmount: total,
                      ),
                    ),
                  );
                },
                child: const Text(
                  'Lanjut ke Pembayaran',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // Kartu putih untuk setiap bagian informasi
  Widget _card(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 3),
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
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 13),
          ...children,
        ],
      ),
    );
  }

  // Baris informasi
  Widget _row(
    String label,
    String value, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: TextStyle(
                color: bold ? ink : muted,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Text(
              value.isEmpty ? '-' : value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: ink,
                fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
