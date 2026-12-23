import 'payment_service.dart';
import 'package:flutter/material.dart';
import 'booking_confirmation_screen.dart';

class SeatSelectionScreen extends StatefulWidget {
  final String bookingId;
  final String origin;
  final String destination;
  final DateTime travelDate;
  final String departureTime;
  final int ticketPrice;
  final int passengerCount;

  final String contactName;
  final String contactPhone;
  final String contactEmail;
  final List<String> passengerNames;
  final List<String> passengerPhones;
  final List<String> passengerEmails;

  const SeatSelectionScreen({
    super.key,
    required this.bookingId,
    required this.origin,
    required this.destination,
    required this.travelDate,
    required this.departureTime,
    required this.ticketPrice,
    required this.passengerCount,
    required this.contactName,
    required this.contactPhone,
    required this.contactEmail,
    required this.passengerNames,
    required this.passengerPhones,
    required this.passengerEmails,
  });

  @override
  State<SeatSelectionScreen> createState() => _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends State<SeatSelectionScreen> {
  static const Color navy = Color(0xFF17365D);
  static const Color blue = Color(0xFF2878B8);
  static const Color ink = Color(0xFF172B4D);
  static const Color muted = Color(0xFF64748B);
  static const Color border = Color(0xFFE2E8F0);
  static const Color background = Color(0xFFF8FAFC);
  static const Color softBlue = Color(0xFFEFF6FF);

  // 18 kursi penumpang.
  // Data kursi terisi dapat dihubungkan ke database nantinya.
  final Set<int> _occupiedSeats = <int>{};
  final Set<int> _selectedSeats = <int>{};

  @override
  void initState() {
    super.initState();
    _loadSeats();
  }

  bool _loadingSeats = true;
  Future<void> _loadSeats() async {
    try {
      final data = await PaymentService.post('/bookings/${widget.bookingId}/seats');
      if (!mounted) return;
      setState(() {
        _occupiedSeats.addAll((data['seats'] as List).cast<int>());
        _loadingSeats = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  String _rupiah(int amount) {
    final s = amount.toString();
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

  void _toggleSeat(int seat) {
    if (_loadingSeats || _occupiedSeats.contains(seat)) return;

    setState(() {
      if (_selectedSeats.contains(seat)) {
        _selectedSeats.remove(seat);
      } else if (_selectedSeats.length < widget.passengerCount) {
        _selectedSeats.add(seat);
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: navy,
              content: Text(
                'Kamu hanya dapat memilih '
                '${widget.passengerCount} kursi.',
              ),
            ),
          );
      }
    });
  }

  void _continueToConfirmation() {
    if (_selectedSeats.length != widget.passengerCount) return;

    final seats = _selectedSeats.toList()..sort();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingConfirmationScreen(
            bookingId: widget.bookingId,
          origin: widget.origin,
          destination: widget.destination,
          travelDate: widget.travelDate,
          departureTime: widget.departureTime,
          ticketPrice: widget.ticketPrice,
          passengerCount: widget.passengerCount,
          seatNumbers: seats,
          contactName: widget.contactName,
          contactPhone: widget.contactPhone,
          contactEmail: widget.contactEmail,
          passengerNames: widget.passengerNames,
          passengerPhones: widget.passengerPhones,
          passengerEmails: widget.passengerEmails,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.ticketPrice * widget.passengerCount;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Pilih Kursi',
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
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 440,
                          ),
                          child: Column(
                            children: [
                              _tripCard(),
                              const SizedBox(height: 14),
                              _seatCard(),
                              const SizedBox(height: 14),
                              _priceCard(total),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            // Tombol bawah juga dibatasi agar tidak terlalu lebar.
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 440,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 49,
                    child: ElevatedButton(
                      onPressed: !_loadingSeats && _selectedSeats.length == widget.passengerCount
                          ? _continueToConfirmation
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: navy,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFCBD5E1),
                        disabledForegroundColor: Colors.white,
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: const Text(
                        'Lanjut ke Ringkasan',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // KARTU INFORMASI PERJALANAN
  Widget _tripCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [navy, blue],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${widget.origin} → ${widget.destination}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${_date(widget.travelDate)} • '
            '${widget.departureTime} WIB',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.passengerCount} penumpang',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // KARTU PEMILIHAN KURSI
  Widget _seatCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          const Text(
            'Pilih Kursi Bus',
            style: TextStyle(
              color: ink,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Pilih ${widget.passengerCount} kursi untuk penumpang.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: muted,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 13),

          if (_loadingSeats) TextButton(onPressed: _loadSeats, child: const Text("Muat ulang ketersediaan kursi")),
          // LEGENDA STATUS KURSI
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 13,
            runSpacing: 7,
            children: [
              _legend(
                Colors.white,
                'Tersedia',
                borderColor: border,
              ),
              _legend(
                navy,
                'Dipilih',
              ),
              _legend(
                const Color(0xFFE2E8F0),
                'Terisi',
              ),
            ],
          ),

          const SizedBox(height: 16),

          // AREA DENAH BUS
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Column(
              children: [
                // BAGIAN DEPAN BUS
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 10,
                  ),
                  decoration: BoxDecoration(
                    color: navy,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.directions_bus_rounded,
                        color: Colors.white,
                        size: 17,
                      ),
                      SizedBox(width: 7),
                      Text(
                        'BAGIAN DEPAN BUS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // KURSI 01, 02 DAN SOPIR
                Row(
                  children: [
                    Expanded(child: _seat(1)),
                    const SizedBox(width: 6),
                    Expanded(child: _seat(2)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _driverSeat(),
                    ),
                  ],
                ),

                const SizedBox(height: 11),

                // PINTU
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDBEAFE),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.door_sliding_outlined,
                          color: navy,
                          size: 18,
                        ),
                        Text(
                          'PINTU',
                          style: TextStyle(
                            color: navy,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 13),

                // BARIS KEDUA: 03 - 06
                _rowLabel('BARIS KEDUA'),
                _seatRow([3, 4], [5, 6]),

                // BARIS KETIGA: 07 - 10
                _rowLabel('BARIS KETIGA'),
                _seatRow([7, 8], [9, 10]),

                // BARIS KEEMPAT: 11 - 14
                _rowLabel('BARIS KEEMPAT'),
                _seatRow([11, 12], [13, 14]),

                // BARIS BELAKANG: 15 - 18
                _rowLabel('BARIS BELAKANG'),
                _seatRow([15, 16], [17, 18]),

                const SizedBox(height: 12),

                // RINGKASAN KURSI
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: softBlue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Kursi dipilih',
                        style: TextStyle(
                          color: muted,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _selectedSeats.isEmpty
                            ? '-'
                            : (_selectedSeats.toList()..sort())
                                .map((e) => e.toString().padLeft(2, '0'))
                                .join(', '),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: navy,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${_selectedSeats.length} dari '
                        '${widget.passengerCount} kursi dipilih',
                        style: const TextStyle(
                          color: blue,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // LABEL BARIS KURSI
  Widget _rowLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 10,
        bottom: 6,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: const TextStyle(
            color: muted,
            fontSize: 9,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }

  // SUSUNAN KIRI, RUANG JALAN, KANAN
  Widget _seatRow(List<int> left, List<int> right) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: left
                  .map(
                    (number) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 3),
                        child: _seat(number),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          // Ruang jalan penumpang di tengah.
          const SizedBox(
            width: 30,
            height: 48,
            child: Center(
              child: RotatedBox(
                quarterTurns: 3,
                child: Text(
                  'RUANG JALAN',
                  maxLines: 1,
                  style: TextStyle(
                    color: muted,
                    fontSize: 7,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: right
                  .map(
                    (number) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 3),
                        child: _seat(number),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  // KARTU KURSI
  Widget _seat(int number) {
    final occupied = _occupiedSeats.contains(number);
    final selected = _selectedSeats.contains(number);

    final Color seatColor = occupied
        ? const Color(0xFFE2E8F0)
        : selected
            ? navy
            : Colors.white;

    final Color seatBorder = selected
        ? navy
        : occupied
            ? const Color(0xFFE2E8F0)
            : border;

    final Color contentColor = occupied
        ? muted
        : selected
            ? Colors.white
            : navy;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: occupied ? null : () => _toggleSeat(number),
          borderRadius: BorderRadius.circular(9),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(
              minHeight: 48,
            ),
            decoration: BoxDecoration(
              color: seatColor,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: seatBorder,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.event_seat_rounded,
                  size: 17,
                  color: contentColor,
                ),
                const SizedBox(height: 2),
                Text(
                  number.toString().padLeft(2, '0'),
                  style: TextStyle(
                    color: contentColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // KURSI SOPIR
  Widget _driverSeat() {
    return Container(
      height: 49,
      decoration: BoxDecoration(
        color: const Color(0xFF334155),
        borderRadius: BorderRadius.circular(9),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.airline_seat_recline_normal_rounded,
            color: Colors.white,
            size: 21,
          ),
          Text(
            'SOPIR',
            style: TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // LEGENDA WARNA
  Widget _legend(
    Color color,
    String label, {
    Color borderColor = Colors.transparent,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 13,
          height: 13,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: muted,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  // KARTU RINCIAN HARGA
  Widget _priceCard(int total) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          _priceRow(
            'Harga per penumpang',
            _rupiah(widget.ticketPrice),
          ),
          _priceRow(
            'Jumlah penumpang',
            '${widget.passengerCount} orang',
          ),
          const Divider(
            height: 18,
            color: border,
          ),
          _priceRow(
            'Subtotal tiket',
            _rupiah(total),
            bold: true,
          ),
        ],
      ),
    );
  }

  Widget _priceRow(
    String label,
    String value, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: bold ? ink : muted,
                fontSize: 12,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: ink,
              fontSize: 12,
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
