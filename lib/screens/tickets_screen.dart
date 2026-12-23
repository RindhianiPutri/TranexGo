import 'payment_screen.dart';
import 'e_ticket_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class TicketsScreen extends StatefulWidget {
  final VoidCallback onFindTrip;

  const TicketsScreen({
    super.key,
    required this.onFindTrip,
  });

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  static const Color _navy = Color(0xFF17365D);
  static const Color _blue = Color(0xFF2878B8);
  static const Color _ink = Color(0xFF172B4D);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _background = Color(0xFFF8FAFC);
  static const Color _softBlue = Color(0xFFEFF6FF);

  // 0 = Sedang berlangsung, 1 = Selesai, 2 = Dibatalkan
  int _tab = 0;

  String _groupOf(Map<String, dynamic> data) {
    final status = (data['status'] ?? '').toString();
    if (status == 'dibatalkan') return 'dibatalkan';
    if (data['paymentStatus'] == 'paid' && ['dikonfirmasi', 'selesai'].contains(status)) return 'selesai';
    if (status == 'selesai') return 'selesai';
    if (status == 'dibatalkan') return 'dibatalkan';
    return 'berlangsung';
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'menunggu_pembayaran':
        return 'Menunggu pembayaran';
      case 'menunggu_pemilihan_kursi':
        return 'Draft';
      case 'dikonfirmasi':
        return 'Dikonfirmasi';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return 'Sedang diverifikasi';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'dikonfirmasi':
        return const Color(0xFF2F6FE4);
      case 'selesai':
        return const Color(0xFF1E9E5A);
      case 'dibatalkan':
        return const Color(0xFFD13F5B);
      default:
        return const Color(0xFFC98A0B);
    }
  }

  String _rupiah(int amount) {
    final s = amount.toString();
    final out = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      out.write(s[i]);
      if ((s.length - i - 1) % 3 == 0 && i != s.length - 1) out.write('.');
    }
    return 'Rp$out';
  }

  String _travelDateText(dynamic value) {
    if (value is Timestamp) {
      final d = value.toDate();
      return '${d.day}/${d.month}/${d.year}';
    }
    final text = (value ?? '').toString();
    if (text.isEmpty) return '-';
    final parsed = DateTime.tryParse(text);
    if (parsed != null) return '${parsed.day}/${parsed.month}/${parsed.year}';
    return text;
  }

  String _seatText(dynamic passengers) {
    if (passengers is! List) return '';
    final seats = <String>[];
    for (final p in passengers) {
      if (p is Map) {
        final s = p['seat'] ?? p['seatNumber'] ?? p['seatNo'] ?? p['kursi'];
        if (s != null && s.toString().isNotEmpty) seats.add(s.toString());
      }
    }
    return seats.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Container(
      color: _background,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: user == null
              ? const Center(child: Text('Silakan login terlebih dahulu.'))
              : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('bookings')
                      .where('userId', isEqualTo: user.uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Gagal memuat tiket: ${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    // Draft internal bukan tiket yang sudah masuk tahap pembayaran.
                    final all = snapshot.data!.docs.where((doc) {
                      final data = doc.data();
                      return data['status'] != 'menunggu_pemilihan_kursi';
                    }).toList()..sort((a, b) {
                        final ta = a.data()['createdAt'];
                        final tb = b.data()['createdAt'];
                        if (ta is Timestamp && tb is Timestamp) {
                          return tb.compareTo(ta);
                        }
                        return 0;
                      });

                    int count(String group) => all
                        .where((d) =>
                            _groupOf(d.data()) ==
                            group)
                        .length;

                    const groups = ['berlangsung', 'selesai', 'dibatalkan'];
                    final selectedGroup = groups[_tab];

                    final shown = all
                        .where((d) =>
                            _groupOf(d.data()) ==
                            selectedGroup)
                        .toList();

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
                      children: [
                        const Text(
                          'Riwayat Tiket',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Semua pesanan perjalananmu.',
                          style: TextStyle(color: _muted, fontSize: 12),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            _tabChip(0, 'Berlangsung', count('berlangsung')),
                            const SizedBox(width: 8),
                            _tabChip(1, 'Selesai', count('selesai')),
                            const SizedBox(width: 8),
                            _tabChip(2, 'Dibatalkan', count('dibatalkan')),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (shown.isEmpty)
                          _emptyState()
                        else
                          for (final doc in shown) _ticketCard(doc.id, doc.data()),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _tabChip(int index, String label, int count) {
    final selected = _tab == index;

    return Expanded(
      child: Material(
        color: selected ? _navy : Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _tab = index),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? _navy : _border),
            ),
            child: Column(
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : _ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$count',
                  style: TextStyle(
                    color: selected ? Colors.white70 : _muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _softBlue,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.confirmation_number_outlined,
              color: _navy,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Belum ada tiket di sini',
            style: TextStyle(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              onPressed: widget.onFindTrip,
              icon: const Icon(Icons.search_rounded, size: 18),
              label: const Text('Cari Perjalanan'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _navy,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ticketCard(String id, Map<String, dynamic> d) {
    final status = (d['status'] ?? 'menunggu_konfirmasi').toString();
    final color = _statusColor(_groupOf(d) == 'selesai' ? 'selesai' : status);
    final plate = (d['plateNumber'] ?? '').toString();
    final seats = d['selectedSeats'] is List && (d['selectedSeats'] as List).isNotEmpty ? (d['selectedSeats'] as List).join(', ') : _seatText(d['passengers']);

    var total = 0;
    final rawTotal = d['totalAmount'] ?? d['totalFare'];
    if (rawTotal is num) total = rawTotal.toInt();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _navy.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (d['bookingCode'] ?? '-').toString(),
                  style: const TextStyle(
                    color: _blue,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  d['paymentStatus'] == 'paid' && ['dikonfirmasi', 'selesai'].contains(status) ? 'Selesai' : _statusLabel(status),
                  style: TextStyle(
                    color: color,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  (d['origin'] ?? '-').toString(),
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: _blue, size: 20),
              Expanded(
                child: Text(
                  (d['destination'] ?? '-').toString(),
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _infoRow(
            Icons.calendar_month_rounded,
            'Tanggal',
            '${_travelDateText(d['travelDate'])}  •  ${d['departureTime'] ?? '-'} WIB',
          ),
          _infoRow(
            Icons.people_alt_outlined,
            'Penumpang',
            '${d['passengerCount'] ?? '-'} orang',
          ),
          if (seats.isNotEmpty)
            _infoRow(Icons.event_seat_rounded, 'Kursi', seats),
          _infoRow(
            Icons.directions_bus_rounded,
            'Plat bus',
            plate.isEmpty ? 'Belum ditetapkan' : plate,
          ),
          const Divider(height: 22, color: _border),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total pembayaran',
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
              ),
              Text(
                _rupiah(total),
                style: const TextStyle(
                  color: _navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          if (d['paymentMode'] == 'sandbox') ...[
            _infoRow(Icons.payment, 'Pembayaran', d['paymentStatus'] == 'paid' ? 'Terverifikasi (Sandbox)' : '${d['paymentStatus'] ?? '-'}'),
            _infoRow(Icons.email_outlined, 'Email', '${d['emailStatus'] ?? 'pending'}'),
          ],
          if (['menunggu_pembayaran','menunggu_konfirmasi'].contains(status) && d['paymentMode'] == 'sandbox')
            TextButton(onPressed: () => _openBooking(id, d, false), child: const Text('Lanjut / cek pembayaran')),
          if (['dikonfirmasi', 'selesai'].contains(status) && d['paymentStatus'] == 'paid' && d['qrPayload'] is String)
            TextButton(onPressed: () => _openBooking(id, d, true), child: const Text('Buka E-Tiket')),
        ],
      ),
    );
  }

  void _openBooking(String id, Map<String, dynamic> d, bool ticket) {
    final booker = Map<String, dynamic>.from(d['booker'] as Map? ?? {});
    final date = DateTime.tryParse('${d['travelDate']}');
    if (date == null) return;
    final seats = (d['selectedSeats'] as List? ?? []).map((v) => int.tryParse('$v') ?? 0).toList();
    final count = (d['passengerCount'] as num?)?.toInt() ?? 0;
    final total = (d['totalAmount'] as num?)?.toInt() ?? 0;
    final origin = '${d['origin']}', destination = '${d['destination']}';
    final name = '${booker['name'] ?? ''}', phone = '${booker['phone'] ?? ''}', email = '${booker['email'] ?? ''}';
    final departure = '${d['departureTime']}';
    Navigator.push(context, MaterialPageRoute(builder: (_) => ticket
      ? ETicketScreen(bookingId: id, bookingCode: '${d['bookingCode']}', qrPayload: '${d['qrPayload']}', origin: origin, destination: destination, travelDate: date, departureTime: departure, passengerCount: count, seatNumbers: seats, contactName: name, contactPhone: phone, contactEmail: email, totalAmount: total, paymentMethod: '${d['paymentMethod']}')
      : PaymentScreen(bookingId: id, origin: origin, destination: destination, travelDate: date, departureTime: departure, passengerCount: count, seatNumbers: seats, contactName: name, contactPhone: phone, contactEmail: email, totalAmount: total)));
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Icon(icon, size: 16, color: _blue),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: _muted, fontSize: 11.5)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: _ink,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
