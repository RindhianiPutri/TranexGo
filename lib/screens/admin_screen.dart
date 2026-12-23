import 'payment_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'admin_fleet_page.dart';
import 'admin_announcements_page.dart';
import 'admin_users_page.dart';
import 'admin_plate_picker.dart';

// Tema warna TranexGo - Navy solid
const Color _purple = Color(0xFF17365D);
const Color _blue = Color(0xFF17365D);
const Color _ink = Color(0xFF172B4D);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE2E8F0);
const Color _softPurple = Color(0xFFEFF6FF);
const Color _bg = Color(0xFFF8FAFC);

// ---------------------------------------------------------------------------
// Helper
// ---------------------------------------------------------------------------

String _pick(Map<String, dynamic> m, List<String> keys) {
  for (final k in keys) {
    final v = m[k];
    if (v != null && v.toString().trim().isNotEmpty) return v.toString();
  }
  return '';
}

String _or(String a, String b) => a.isEmpty ? b : a;

int _toInt(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

int _digits(String v) => int.tryParse(v.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

DateTime? _ts(dynamic v) => v is Timestamp ? v.toDate() : null;

String _rupiah(int v) {
  final s = v.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return 'Rp${v < 0 ? '-' : ''}$buf';
}

const _bulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _fmtDate(DateTime d) => '${d.day} ${_bulan[d.month - 1]} ${d.year}';

String _fmtDateTime(DateTime d) =>
    '${_fmtDate(d)}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

const _statusLabels = {
  'menunggu_pemilihan_kursi': 'Draft',
  'menunggu_pembayaran': 'Menunggu pembayaran',
  'menunggu_konfirmasi': 'Sedang diverifikasi',
  'legacy_dikonfirmasi': 'Dikonfirmasi (lama)',
  'legacy_selesai': 'Selesai (lama)',
  'dikonfirmasi': 'Selesai',
  'selesai': 'Selesai',
  'dibatalkan': 'Dibatalkan',
};

const _statusColors = {
  'dikonfirmasi': Color(0xFF2F6FE4),
  'selesai': Color(0xFF1E9E5A),
  'dibatalkan': Color(0xFFD13F5B),
};

String _statusLabel(String s) => _statusLabels[s] ?? 'Menunggu';

Color _statusColor(String s) => _statusColors[s] ?? const Color(0xFFC98A0B);

String _normalizeStatus(dynamic s) {
  final v = (s ?? '').toString();
  return _statusLabels.containsKey(v) ? v : 'menunggu_konfirmasi';
}

void _snack(ScaffoldMessengerState m, String text) =>
    m.showSnackBar(SnackBar(content: Text(text)));

// ---------------------------------------------------------------------------
// Model pemesanan (membaca format baru dan format lama)
// ---------------------------------------------------------------------------

class _Booking {
  final String id, code, origin, destination, travelDate, departureTime;
  final String status, name, phone, email;
  final String paymentStatus, emailStatus;
  final int totalAmount, serviceFee;
  final int passengerCount, ticketPrice, totalFare;
  final DateTime? createdAt;
  final List<String> passengerLines;

  const _Booking({
    required this.id,
    required this.code,
    required this.origin,
    required this.destination,
    required this.travelDate,
    required this.departureTime,
    required this.passengerCount,
    required this.ticketPrice,
    required this.totalFare,
    required this.status,
    required this.paymentStatus,
    required this.emailStatus,
    required this.totalAmount,
    required this.serviceFee,
    required this.createdAt,
    required this.name,
    required this.phone,
    required this.email,
    required this.passengerLines,
  });

  factory _Booking.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();

    Map<String, dynamic> asMap(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

    final booker = asMap(d['booker']);
    final passengers = d['passengers'] is List
        ? (d['passengers'] as List).whereType<Map>().map(asMap).toList()
        : <Map<String, dynamic>>[];
    final first = passengers.isEmpty ? <String, dynamic>{} : passengers.first;

    final c = _toInt(d['passengerCount']);
    final count = c > 0 ? c : (passengers.isEmpty ? 1 : passengers.length);
    final price = _toInt(d['ticketPrice']);
    final tf = _toInt(d['totalFare']);
    final td = d['travelDate'];

    final lines = <String>[
      for (var i = 0; i < passengers.length; i++)
        () {
          final p = passengers[i];
          final pn = _pick(p, ['name', 'nama', 'fullName']);
          final seat = _pick(p, ['seat', 'seatNumber', 'seatNo', 'kursi']);
          final label = pn.isEmpty ? 'Penumpang ${i + 1}' : pn;
          return seat.isEmpty ? label : '$label  •  Kursi $seat';
        }(),
    ];

    return _Booking(
      id: doc.id,
      code: (d['bookingCode'] ?? doc.id).toString(),
      origin: (d['origin'] ?? '-').toString(),
      destination: (d['destination'] ?? '-').toString(),
      travelDate:
          td is Timestamp ? _fmtDate(td.toDate()) : (td?.toString() ?? ''),
      departureTime: (d['departureTime'] ?? '').toString(),
      passengerCount: count,
      ticketPrice: price,
      totalFare: tf == 0 ? price * count : tf,
      status: d['paymentStatus'] != 'paid' && ['dikonfirmasi','selesai'].contains(d['status'])
          ? "legacy_${d['status']}" : _normalizeStatus(d['status']),
      paymentStatus: '${d['paymentStatus'] ?? 'legacy'}',
      emailStatus: '${d['emailStatus'] ?? 'pending'}',
      serviceFee: _toInt(d['serviceFee']),
      totalAmount: d['totalAmount'] == null ? (tf == 0 ? price * count : tf) + _toInt(d['serviceFee']) : _toInt(d['totalAmount']),
      createdAt: _ts(d['createdAt']),
      name: _or(
          _pick(booker, ['name']), _pick(first, ['name', 'nama', 'fullName'])),
      phone: _or(
          _pick(booker, ['phone']), _pick(first, ['phone', 'telepon', 'noHp'])),
      email: _or(_pick(booker, ['email']), (d['userEmail'] ?? '').toString()),
      passengerLines: lines,
    );
  }

  String get route => '$origin → $destination';

  String get schedule {
    final parts = [
      if (travelDate.isNotEmpty) travelDate,
      if (departureTime.isNotEmpty) departureTime,
    ];
    return parts.isEmpty ? '-' : parts.join(' • ');
  }

  bool get countsAsRevenue => paymentStatus == 'paid' && (status == 'dikonfirmasi' || status == 'selesai');

  String get searchText =>
      [code, origin, destination, name, phone, email].join(' ').toLowerCase();
}

// ---------------------------------------------------------------------------
// Menu
// ---------------------------------------------------------------------------

class _Menu {
  final String label;
  final IconData icon;
  const _Menu(this.label, this.icon);
}

const List<_Menu> _menus = [
  _Menu('Dashboard', Icons.home_outlined),
  _Menu('Perjalanan', Icons.calendar_month_outlined),
  _Menu('Pemesanan', Icons.confirmation_number_outlined),
  _Menu('Armada', Icons.directions_bus_outlined),
  _Menu('Laporan', Icons.bar_chart_rounded),
  _Menu('Analitik', Icons.analytics_outlined),
  _Menu('Pengaturan', Icons.settings_outlined),
  _Menu('Pengumuman', Icons.campaign_outlined),
  _Menu('Pengguna', Icons.people_outline_rounded),
];

// ---------------------------------------------------------------------------
// Halaman utama admin (sidebar + konten)
// ---------------------------------------------------------------------------

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _index = 0;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
      FirebaseFirestore.instance.collection('bookings').snapshots();

  Widget _sidebar(BuildContext ctx, {required bool inDrawer}) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';

    return Container(
      color: Colors.white,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_purple, _blue],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.directions_bus_rounded,
                          color: Colors.white, size: 21),
                    ),
                    const SizedBox(width: 10),
                    const Text.rich(
                      TextSpan(children: [
                        TextSpan(text: 'Tranex', style: TextStyle(color: _ink)),
                        TextSpan(text: 'Go', style: TextStyle(color: _purple)),
                      ]),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: _softPurple,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Admin',
                        style: TextStyle(
                          color: _purple,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              for (var i = 0; i < _menus.length; i++)
                _SidebarItem(
                  menu: _menus[i],
                  selected: _index == i,
                  onTap: () {
                    setState(() => _index = i);
                    if (inDrawer) Navigator.of(ctx).pop();
                  },
                ),
              const Spacer(),
              const Divider(color: _border),
              const SizedBox(height: 6),
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: _softPurple,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person_outline_rounded,
                        color: _purple, size: 19),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Admin',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          email,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _muted, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Keluar',
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    icon: const Icon(Icons.logout_rounded, color: _ink),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content() {
    // Menu yang tidak membutuhkan bookings tetap bisa dibuka secara mandiri.
    switch (_index) {
      case 1:
        return const _TripsPage();
      case 3:
        return const AdminFleetPage();
      case 6:
        return const _SettingsPage();
      case 7:
        return const AdminAnnouncementsPage();
      case 8:
        return const AdminUsersPage();
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Gagal memuat data: ${snapshot.error}'),
            ),
          );
        }

        final bookings =
            (snapshot.data?.docs ?? []).map(_Booking.fromDoc).where((b) => b.status != 'menunggu_pemilihan_kursi').toList()
              ..sort((a, b) {
                final da = a.createdAt, db = b.createdAt;
                if (da == null && db == null) return 0;
                if (da == null) return 1;
                if (db == null) return -1;
                return db.compareTo(da);
              });

        final pages = <Widget>[
          _DashboardPage(
            bookings: bookings,
            onOpenBookings: () => setState(() => _index = 2),
          ),
          const _TripsPage(),
          _BookingsPage(bookings: bookings),
          const AdminFleetPage(),
          _ReportsPage(bookings: bookings),
          _LearningAnalyticsPage(bookings: bookings),
          const _SettingsPage(),
          const AdminAnnouncementsPage(),
          const AdminUsersPage(),
        ];

        return pages[_index];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 900) {
          return Scaffold(
            backgroundColor: _bg,
            body: Row(
              children: [
                SizedBox(width: 250, child: _sidebar(context, inDrawer: false)),
                const VerticalDivider(width: 1, color: _border),
                Expanded(child: _content()),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: _ink,
            elevation: 0,
            title: Text(
              _menus[_index].label,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ),
          drawer: Drawer(
            child: Builder(builder: (ctx) => _sidebar(ctx, inDrawer: true)),
          ),
          body: _content(),
        );
      },
    );
  }
}

class _SidebarItem extends StatelessWidget {
  final _Menu menu;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.menu,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? _purple : _ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? _softPurple : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(menu.icon, size: 20, color: color),
              const SizedBox(width: 12),
              Text(
                menu.label,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Komponen bersama
// ---------------------------------------------------------------------------

class _PageScroll extends StatelessWidget {
  final String title, subtitle;
  final List<Widget> children;

  const _PageScroll({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          children: [
            Text(
              title,
              style: const TextStyle(
                color: _ink,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12)),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const _Card({required this.child, this.padding = const EdgeInsets.all(18)});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17365D).withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip(this.status);

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _statusLabel(status),
        style:
            TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Baris dengan batang progres (dipakai di Laporan dan Analitik).
class _ProgressRow extends StatelessWidget {
  final String left, right;
  final double progress;
  final Color color;
  final TextStyle rightStyle;
  final double height;

  const _ProgressRow({
    required this.left,
    required this.right,
    required this.progress,
    required this.color,
    this.rightStyle = const TextStyle(color: _muted, fontSize: 11),
    this.height = 9,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  left,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(right, style: rightStyle),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: height,
              backgroundColor: _softPurple,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Daftar 5 rute teratas dengan batang progres.
List<Widget> _routeBars(List<MapEntry<String, int>> routes, String unit) {
  if (routes.isEmpty) return const [];
  final max = routes.first.value;
  return [
    for (var i = 0; i < routes.length && i < 5; i++)
      _ProgressRow(
        left: '${i + 1}. ${routes[i].key}',
        right: '${routes[i].value} $unit',
        progress: max == 0 ? 0.0 : routes[i].value / max,
        color: _blue,
      ),
  ];
}

Widget _sectionTitle(String title, String subtitle) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
            color: _ink, fontSize: 16, fontWeight: FontWeight.w900),
      ),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: _muted, fontSize: 11)),
    ],
  );
}

Widget _detailRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child:
              Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(
                color: _ink, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

Widget _field(TextEditingController c, String label,
    {String? hint, bool number = false}) {
  return TextField(
    controller: c,
    keyboardType: number ? TextInputType.number : null,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      border: const OutlineInputBorder(),
    ),
  );
}

Widget _periodButton(
  String value,
  List<String> items,
  ValueChanged<String> onChanged, {
  bool underline = true,
}) {
  return DropdownButton<String>(
    value: value,
    underline: underline ? null : const SizedBox(),
    items: [for (final p in items) DropdownMenuItem(value: p, child: Text(p))],
    onChanged: (v) {
      if (v != null) onChanged(v);
    },
  );
}

InputDecoration _filledDecoration() {
  OutlineInputBorder b() => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      );
  return InputDecoration(
    filled: true,
    fillColor: _bg,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    border: b(),
    enabledBorder: b(),
  );
}

Widget _moneyRow(String label, int amount,
    {bool bold = false, bool money = true}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: _ink,
              fontSize: 12,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w500,
            ),
          ),
        ),
        Text(
          money ? _rupiah(amount) : '$amount',
          style: TextStyle(
            color: _ink,
            fontSize: 12,
            fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Dashboard
// ---------------------------------------------------------------------------

class _DashboardPage extends StatefulWidget {
  final List<_Booking> bookings;
  final VoidCallback onOpenBookings;

  const _DashboardPage({required this.bookings, required this.onOpenBookings});

  @override
  State<_DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<_DashboardPage> {
  String _selectedPeriod = 'Harian';
  String _selectedMetric = 'Jumlah Pemesanan';

  static const _metrics = [
    'Jumlah Pemesanan',
    'Tiket Terjual',
    'Pendapatan',
    'Keuntungan',
    'Akun Terdaftar',
  ];
  static const _periods = ['Harian', 'Mingguan', 'Bulanan', 'Tahunan'];

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.collection('users').snapshots(),
      builder: (context, userSnap) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.collection('expenses').snapshots(),
          builder: (context, expSnap) {
            final userDates = <DateTime>[
              for (final doc in userSnap.data?.docs ?? [])
                if (doc.data()['role'] != 'admin' &&
                    doc.data()['createdAt'] is Timestamp)
                  (doc.data()['createdAt'] as Timestamp).toDate(),
            ];

            final expenseList = <MapEntry<DateTime, int>>[
              for (final doc in expSnap.data?.docs ?? [])
                if (doc.data()['date'] is Timestamp)
                  MapEntry((doc.data()['date'] as Timestamp).toDate(),
                      _toInt(doc.data()['amount'])),
            ];

            return _buildContent(context, userDates, expenseList);
          },
        );
      },
    );
  }

  Widget _labeled(String label, List<String> items, String value,
      ValueChanged<String> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
              color: _muted, fontSize: 11, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          value: value,
          isExpanded: true,
          decoration: _filledDecoration(),
          items: [
            for (final i in items) DropdownMenuItem(value: i, child: Text(i)),
          ],
          onChanged: (v) {
            if (v != null) setState(() => onChanged(v));
          },
        ),
      ],
    );
  }

  // Kartu analisis penjualan tiket (tingkat penjualan + rekomendasi)
  Widget _salesAnalysis(List<_Booking> bookings) {
    final total = bookings.length;
    final success = bookings.where((b) => b.countsAsRevenue).length;
    final cancelled = bookings.where((b) => b.status == 'dibatalkan').length;
    final waiting =
        bookings.where((b) => ['menunggu_pembayaran', 'menunggu_konfirmasi'].contains(b.status)).length;

    final successRate = total == 0 ? 0 : success * 100 ~/ total;
    final cancelRate = total == 0 ? 0 : cancelled * 100 ~/ total;

    final routeCounts = <String, int>{};
    for (final b in bookings.where((b) => b.countsAsRevenue)) {
      routeCounts[b.route] = (routeCounts[b.route] ?? 0) + b.passengerCount;
    }
    final routes = routeCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final level = total == 0
        ? 'Belum ada data'
        : successRate >= 70
            ? 'Tinggi'
            : successRate >= 40
                ? 'Sedang'
                : 'Rendah';

    final tips = <String>[
      if (total == 0)
        'Belum ada pemesanan. Mulai dengan mempromosikan aplikasi dan jadwal yang tersedia.'
      else ...[
        if (routes.isNotEmpty)
          'Rute ${routes.first.key} paling laris. Pastikan armada dan jadwal rute ini selalu tersedia.',
        if (routes.length > 1)
          'Rute ${routes.last.key} paling sepi. Coba beri promo atau tambah jadwal di jam ramai.',
        if (cancelRate >= 20)
          'Pembatalan cukup tinggi ($cancelRate%). Periksa penyebabnya, misalnya jadwal atau harga.',
        if (waiting > 0)
          'Ada $waiting pemesanan menunggu pembayaran atau verifikasi sistem.',
        if (successRate < 40)
          'Tingkat penjualan masih rendah. Pertimbangkan promosi atau diskon untuk menarik penumpang.',
      ],
    ];

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Analisis Penjualan Tiket',
              'Tingkat penjualan dan rekomendasi dari seluruh pemesanan.'),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _softPurple,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Tingkat penjualan: $level',
              style: const TextStyle(
                  color: _ink, fontSize: 13, fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 14),
          _ProgressRow(
            left: 'Pemesanan berhasil',
            right: '$success dari $total ($successRate%)',
            progress: successRate / 100,
            color: const Color(0xFF16A34A),
          ),
          _ProgressRow(
            left: 'Dibatalkan',
            right: '$cancelled dari $total ($cancelRate%)',
            progress: cancelRate / 100,
            color: Colors.red,
          ),
          const Divider(color: _border),
          const Text(
            'Rekomendasi:',
            style: TextStyle(
                color: _ink, fontWeight: FontWeight.w900, fontSize: 12),
          ),
          const SizedBox(height: 6),
          for (final t in tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('•  $t',
                  style: const TextStyle(
                      color: _muted, fontSize: 11, height: 1.5)),
            ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    List<DateTime> userDates,
    List<MapEntry<DateTime, int>> expenseList,
  ) {
    final bookings = widget.bookings;

    final totalPassengers = bookings
        .where((b) => b.status != 'dibatalkan')
        .fold<int>(0, (sum, b) => sum + b.passengerCount);

    final revenue = bookings
        .where((b) => b.countsAsRevenue)
        .fold<int>(0, (sum, b) => sum + b.totalAmount);

    final waiting =
        bookings.where((b) => ['menunggu_pembayaran', 'menunggu_konfirmasi'].contains(b.status)).length;

    // Periode grafik
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));

    final (periods, periodSubtitle) = switch (_selectedPeriod) {
      'Harian' => (
          [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))],
          '7 hari terakhir'
        ),
      'Mingguan' => (
          [for (var i = 6; i >= 0; i--) monday.subtract(Duration(days: i * 7))],
          '7 minggu terakhir'
        ),
      'Bulanan' => (
          [for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i, 1)],
          '6 bulan terakhir'
        ),
      _ => (
          [for (var i = 4; i >= 0; i--) DateTime(now.year - i, 1, 1)],
          '5 tahun terakhir'
        ),
    };

    DateTime periodEnd(DateTime p) => switch (_selectedPeriod) {
          'Harian' => p.add(const Duration(days: 1)),
          'Mingguan' => p.add(const Duration(days: 7)),
          'Bulanan' => DateTime(p.year, p.month + 1, 1),
          _ => DateTime(p.year + 1, 1, 1),
        };

    bool within(DateTime d, DateTime p) =>
        !d.isBefore(p) && d.isBefore(periodEnd(p));

    double metricFor(DateTime p) {
      if (_selectedMetric == 'Akun Terdaftar') {
        return userDates.where((d) => within(d, p)).length.toDouble();
      }

      final data = bookings
          .where((b) => b.createdAt != null && within(b.createdAt!, p))
          .toList();

      final rev = data
          .where((b) => b.countsAsRevenue)
          .fold<int>(0, (sum, b) => sum + b.totalAmount);

      final value = switch (_selectedMetric) {
        'Jumlah Pemesanan' => data.length,
        'Tiket Terjual' => data
            .where((b) => b.status != 'dibatalkan')
            .fold<int>(0, (sum, b) => sum + b.passengerCount),
        'Keuntungan' => rev -
            expenseList
                .where((e) => within(e.key, p))
                .fold<int>(0, (sum, e) => sum + e.value),
        _ => rev,
      };
      return value.toDouble();
    }

    final values = periods.map(metricFor).toList();
    final maxValue = values.fold<double>(1, (m, v) => v > m ? v : m);
    final isMoney =
        _selectedMetric == 'Pendapatan' || _selectedMetric == 'Keuntungan';

    String formatChartValue(double value) {
      if (!isMoney) return value.toInt().toString();
      final sign = value < 0 ? '-' : '';
      final abs = value.abs();
      if (abs >= 1000000) {
        return '${sign}Rp${(abs / 1000000).toStringAsFixed(1)}jt';
      }
      if (abs >= 1000) return '${sign}Rp${(abs / 1000).toStringAsFixed(0)}rb';
      return '${sign}Rp${abs.toInt()}';
    }

    String periodLabel(DateTime p) {
      if (_selectedPeriod == 'Harian' || _selectedPeriod == 'Mingguan') {
        return '${p.day}/${p.month}';
      }
      return _selectedPeriod == 'Bulanan'
          ? '${p.month}/${p.year}'
          : '${p.year}';
    }

    final totalValue = values.fold<double>(0, (s, v) => s + v).toInt();

    return _PageScroll(
      title: 'Dashboard Admin',
      subtitle: 'Kelola perjalanan, pemesanan, dan armada TranexGo.',
      children: [
        // KARTU STATISTIK
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 480 ? 2 : 1);
            const gap = 14.0;
            final w = (c.maxWidth - gap * (cols - 1)) / cols;

            Widget stat(IconData icon, String label, String value) {
              return SizedBox(
                width: w,
                child: _Card(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _softPurple,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(icon, color: _purple, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label,
                                style: const TextStyle(
                                    color: _muted, fontSize: 11)),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                value,
                                style: const TextStyle(
                                  color: _ink,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                stat(Icons.confirmation_number_outlined, 'Total Pemesanan',
                    '${bookings.length}'),
                stat(Icons.people_outline_rounded, 'Total Penumpang',
                    '$totalPassengers'),
                stat(Icons.account_balance_wallet_outlined, 'Pendapatan',
                    _rupiah(revenue)),
                stat(Icons.hourglass_bottom_rounded, 'Menunggu Pembayaran',
                    '$waiting'),
              ],
            );
          },
        ),

        const SizedBox(height: 18),

        // GRAFIK ANALISIS
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Statistik dan Analisis',
                style: TextStyle(
                    color: _ink, fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(periodSubtitle,
                  style: const TextStyle(color: _muted, fontSize: 11)),
              const SizedBox(height: 12),
              _labeled('Jenis Statistik', _metrics, _selectedMetric,
                  (v) => _selectedMetric = v),
              const SizedBox(height: 12),
              _labeled('Periode', _periods, _selectedPeriod,
                  (v) => _selectedPeriod = v),
              const SizedBox(height: 18),

              // KETERANGAN TOTAL
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _softPurple,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total $_selectedMetric',
                        style: const TextStyle(color: _muted, fontSize: 11)),
                    const SizedBox(height: 4),
                    Text(
                      isMoney ? _rupiah(totalValue) : '$totalValue',
                      style: const TextStyle(
                          color: _ink,
                          fontSize: 20,
                          fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // BATANG GRAFIK
              SizedBox(
                height: 170,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < periods.length; i++)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                formatChartValue(values[i]),
                                style: const TextStyle(
                                  color: _ink,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              width: 26,
                              height: values[i] <= 0
                                  ? 4
                                  : 110 * values[i] / maxValue,
                              decoration: BoxDecoration(
                                color: _blue,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(periodLabel(periods[i]),
                                style: const TextStyle(
                                    color: _muted, fontSize: 9)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // ANALISIS PENJUALAN TIKET
        _salesAnalysis(bookings),

        const SizedBox(height: 18),

        // PEMESANAN TERBARU
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pemesanan Terbaru',
                      style: TextStyle(
                          color: _ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onOpenBookings,
                    child: const Text(
                      'Lihat Semua',
                      style: TextStyle(
                        color: _purple,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              if (bookings.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text('Belum ada pemesanan.',
                        style: TextStyle(color: _muted)),
                  ),
                )
              else
                for (final b in bookings.take(5))
                  InkWell(
                    onTap: () => _showBookingDetail(context, b),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${b.code}  •  ${b.name.isEmpty ? '-' : b.name}',
                                  style: const TextStyle(
                                    color: _ink,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${b.route}  •  ${b.schedule}',
                                  style: const TextStyle(
                                      color: _muted, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StatusChip(b.status),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pemesanan
// ---------------------------------------------------------------------------

class _BookingsPage extends StatefulWidget {
  final List<_Booking> bookings;

  const _BookingsPage({required this.bookings});

  @override
  State<_BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<_BookingsPage> {
  final _searchController = TextEditingController();
  String _query = '';
  String _statusFilter = 'semua';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.bookings.where((b) {
      if (_statusFilter == 'menunggu_pembayaran') {
        if (!['menunggu_pembayaran','menunggu_konfirmasi'].contains(b.status)) return false;
      } else if (_statusFilter != 'semua' && b.status != _statusFilter) { return false; }
      return _query.isEmpty || b.searchText.contains(_query);
    }).toList();

    return _PageScroll(
      title: 'Pemesanan Tiket',
      subtitle: 'Pantau pemesanan, pembayaran dan pengiriman tiket secara otomatis.',
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 420,
              child: TextField(
                controller: _searchController,
                onChanged: (v) =>
                    setState(() => _query = v.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Cari nomor pesanan, nama, email, telepon...',
                  hintStyle: const TextStyle(color: _muted, fontSize: 13),
                  prefixIcon: const Icon(Icons.search_rounded, color: _muted),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: _purple, width: 1.4),
                  ),
                ),
              ),
            ),
            Container(
              width: 200,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _border),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _statusFilter,
                  isExpanded: true,
                  style: const TextStyle(color: _ink, fontSize: 13),
                  items: const [
                    DropdownMenuItem(
                        value: 'semua', child: Text('Semua Status')),
                    DropdownMenuItem(
                        value: 'menunggu_pembayaran', child: Text('Menunggu pembayaran')),
                    DropdownMenuItem(
                        value: 'dikonfirmasi', child: Text('Selesai (pembayaran)')),
                    DropdownMenuItem(value: 'legacy_dikonfirmasi', child: Text('Dikonfirmasi (lama)')),
                    DropdownMenuItem(value: 'legacy_selesai', child: Text('Selesai (lama)')),
                    DropdownMenuItem(value: 'selesai', child: Text('Perjalanan selesai')),
                    DropdownMenuItem(
                        value: 'dibatalkan', child: Text('Dibatalkan')),
                  ],
                  onChanged: (v) =>
                      setState(() => _statusFilter = v ?? 'semua'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _Card(
          padding: const EdgeInsets.all(8),
          child: filtered.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: Text(
                      widget.bookings.isEmpty
                          ? 'Belum ada pemesanan.'
                          : 'Tidak ada hasil yang cocok.',
                      style: const TextStyle(color: _muted),
                    ),
                  ),
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 26,
                    headingTextStyle: const TextStyle(
                        color: _ink, fontSize: 12, fontWeight: FontWeight.w800),
                    dataTextStyle: const TextStyle(color: _ink, fontSize: 12),
                    columns: [
                      for (final c in [
                        'No',
                        'No. Pesanan',
                        'Nama',
                        'Email',
                        'Rute',
                        'Berangkat',
                        'Jumlah',
                        'Biaya layanan',
                        'Total bayar',
                        'Status',
                        'Aksi',
                      ])
                        DataColumn(label: Text(c)),
                    ],
                    rows: [
                      for (var i = 0; i < filtered.length; i++)
                        DataRow(
                          cells: [
                            DataCell(Text('${i + 1}')),
                            DataCell(Text(filtered[i].code)),
                            DataCell(Text(filtered[i].name.isEmpty
                                ? '-'
                                : filtered[i].name)),
                            DataCell(Text(filtered[i].email.isEmpty
                                ? '-'
                                : filtered[i].email)),
                            DataCell(Text(filtered[i].route)),
                            DataCell(Text(filtered[i].schedule)),
                            DataCell(Text('${filtered[i].passengerCount}')),
                            DataCell(Text(_rupiah(filtered[i].serviceFee))),
                            DataCell(Text(_rupiah(filtered[i].totalAmount))),
                            DataCell(_StatusChip(filtered[i].status)),
                            DataCell(
                              IconButton(
                                tooltip: 'Lihat detail',
                                icon: const Icon(Icons.visibility_outlined,
                                    color: _purple, size: 20),
                                onPressed: () =>
                                    _showBookingDetail(context, filtered[i]),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 10),
        Text(
          'Menampilkan ${filtered.length} dari ${widget.bookings.length} pemesanan',
          style: const TextStyle(color: _muted, fontSize: 11),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Detail pemesanan (monitoring; kirim ulang jika email gagal)
// ---------------------------------------------------------------------------

Future<void> _showBookingDetail(BuildContext context, _Booking b) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      Future<void> resend() async {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(dialogContext).pop();
        try {
          final result = await PaymentService.post('/admin/bookings/${b.id}/resend-email');
          _snack(messenger, 'Status email: ${result['emailStatus'] ?? '-'}');
        } catch (e) { _snack(messenger, 'Gagal mengirim ulang email: $e'); }
      }

      return AlertDialog(
        backgroundColor: Colors.white,
        title: Row(
          children: [
            Expanded(
              child: Text(
                b.code,
                style: const TextStyle(
                    color: _ink, fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ),
            _StatusChip(b.status),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _detailRow('Rute', b.route),
                _detailRow('Berangkat', b.schedule),
                PlateRow(bookingId: b.id),
                _detailRow('Jumlah penumpang', '${b.passengerCount} orang'),
                _detailRow('Harga tiket', _rupiah(b.ticketPrice)),
                _detailRow('Subtotal tiket', _rupiah(b.totalFare)),
                _detailRow('Biaya layanan', _rupiah(b.serviceFee)),
                _detailRow('Total bayar', _rupiah(b.totalAmount)),
                _detailRow('Pembayaran', b.paymentStatus),
                _detailRow('Email tiket', b.emailStatus),
                _detailRow('Dipesan',
                    b.createdAt == null ? '' : _fmtDateTime(b.createdAt!)),
                const Divider(height: 24, color: _border),
                _detailRow('Nama pemesan', b.name),
                _detailRow('Email', b.email),
                _detailRow('Telepon', b.phone),
                if (b.passengerLines.isNotEmpty) ...[
                  const Divider(height: 24, color: _border),
                  const Text(
                    'Penumpang',
                    style: TextStyle(
                        color: _ink, fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  for (final line in b.passengerLines)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Text(line,
                          style: const TextStyle(color: _ink, fontSize: 12)),
                    ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
          if (b.countsAsRevenue && b.emailStatus == 'failed')
            TextButton(onPressed: resend, child: const Text('Kirim ulang email')),
        ],
      );
    },
  );
}

// ---------------------------------------------------------------------------
// Laporan
// ---------------------------------------------------------------------------

class _ReportsPage extends StatefulWidget {
  final List<_Booking> bookings;

  const _ReportsPage({required this.bookings});

  @override
  State<_ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<_ReportsPage> {
  String _selectedPeriod = 'Bulanan';

  static const _periods = ['Harian', 'Mingguan', 'Bulanan', 'Tahunan', 'Semua'];

  DateTime _startDate() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return switch (_selectedPeriod) {
      'Harian' => today,
      'Mingguan' => today.subtract(Duration(days: now.weekday - 1)),
      'Bulanan' => DateTime(now.year, now.month, 1),
      'Tahunan' => DateTime(now.year, 1, 1),
      _ => DateTime(2000),
    };
  }

  bool _isInPeriod(DateTime? date) {
    if (date == null) return false;
    return _selectedPeriod == 'Semua' || !date.isBefore(_startDate());
  }

  Future<void> _addExpense() async {
    final description = TextEditingController();
    final amount = TextEditingController();
    final category = TextEditingController();
    var selectedDate = DateTime.now();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Tambah Pengeluaran'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 12,
                  children: [
                    _field(description, 'Keterangan pengeluaran'),
                    _field(category, 'Kategori',
                        hint: 'Contoh: BBM, Perawatan, Gaji'),
                    _field(amount, 'Jumlah pengeluaran (Rp)', number: true),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Tanggal pengeluaran'),
                      subtitle: Text(
                        '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                      ),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (description.text.trim().isEmpty ||
                        category.text.trim().isEmpty ||
                        _digits(amount.text) <= 0) {
                      _snack(ScaffoldMessenger.of(dialogContext),
                          'Lengkapi semua data dengan benar.');
                      return;
                    }
                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      try {
        await FirebaseFirestore.instance.collection('expenses').add({
          'description': description.text.trim(),
          'category': category.text.trim(),
          'amount': _digits(amount.text),
          'date': Timestamp.fromDate(selectedDate),
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': FirebaseAuth.instance.currentUser?.uid,
        });
        if (mounted) {
          _snack(
              ScaffoldMessenger.of(context), 'Pengeluaran berhasil disimpan.');
        }
      } catch (e) {
        if (mounted) {
          _snack(
              ScaffoldMessenger.of(context), 'Gagal menyimpan pengeluaran: $e');
        }
      }
    }

    description.dispose();
    amount.dispose();
    category.dispose();
  }

  Future<void> _deleteExpense(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Pengeluaran?'),
        content:
            const Text('Data pengeluaran ini akan dihapus secara permanen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance.collection('expenses').doc(id).delete();
      if (mounted) {
        _snack(ScaffoldMessenger.of(context), 'Pengeluaran berhasil dihapus.');
      }
    } catch (e) {
      if (mounted) {
        _snack(
            ScaffoldMessenger.of(context), 'Gagal menghapus pengeluaran: $e');
      }
    }
  }

  static const _balanceFields = {
    'cash': 'Kas / Uang Tunai',
    'vehicles': 'Aset Kendaraan',
    'equipment': 'Peralatan',
    'liabilities': 'Total Utang',
    'equity': 'Modal Pemilik',
  };

  Future<void> _editBalanceSheet(Map<String, dynamic> data) async {
    final ctrls = {
      for (final k in _balanceFields.keys)
        k: TextEditingController(text: '${data[k] ?? 0}'),
    };

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Atur Data Neraca'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              for (final e in _balanceFields.entries)
                _field(ctrls[e.key]!, '${e.value} (Rp)', number: true),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Simpan Neraca'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        await FirebaseFirestore.instance
            .collection('finance_settings')
            .doc('balance_sheet')
            .set({
          for (final k in _balanceFields.keys) k: _digits(ctrls[k]!.text),
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': FirebaseAuth.instance.currentUser?.uid,
        });
        if (mounted) {
          _snack(
              ScaffoldMessenger.of(context), 'Data neraca berhasil disimpan.');
        }
      } catch (e) {
        if (mounted) {
          _snack(ScaffoldMessenger.of(context), 'Gagal menyimpan neraca: $e');
        }
      }
    }

    for (final c in ctrls.values) {
      c.dispose();
    }
  }

  Widget _statCard(IconData icon, String title, String value, Color color) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(color: _muted, fontSize: 11)),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                      color: _ink, fontSize: 17, fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _expenseTile(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final date = _ts(data['date']);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _softPurple,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.receipt_long_outlined,
                color: _purple, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${data['description'] ?? '-'}',
                  style: const TextStyle(
                      color: _ink, fontWeight: FontWeight.w800, fontSize: 12),
                ),
                Text(
                  '${data['category'] ?? '-'} • ${date == null ? '-' : '${date.day}/${date.month}/${date.year}'}',
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
              ],
            ),
          ),
          Text(
            _rupiah(_toInt(data['amount'])),
            style: const TextStyle(
                color: _ink, fontWeight: FontWeight.w800, fontSize: 11),
          ),
          IconButton(
            tooltip: 'Hapus pengeluaran',
            onPressed: () => _deleteExpense(doc.id),
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _balanceCard(Map<String, dynamic> data) {
    final cash = _toInt(data['cash']);
    final vehicles = _toInt(data['vehicles']);
    final equipment = _toInt(data['equipment']);
    final liabilities = _toInt(data['liabilities']);
    final equity = _toInt(data['equity']);

    final totalAssets = cash + vehicles + equipment;
    final totalLE = liabilities + equity;
    final difference = totalAssets - totalLE;
    final balanced = difference == 0;

    const heading =
        TextStyle(color: _purple, fontWeight: FontWeight.w900, fontSize: 12);

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _sectionTitle('Neraca Keuangan',
                    'Posisi aset, kewajiban, dan modal usaha.'),
              ),
              IconButton(
                tooltip: 'Edit neraca',
                onPressed: () => _editBalanceSheet(data),
                icon: const Icon(Icons.edit_outlined, color: _purple),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('ASET', style: heading),
          _moneyRow('Kas / Uang Tunai', cash),
          _moneyRow('Aset Kendaraan', vehicles),
          _moneyRow('Peralatan', equipment),
          const Divider(color: _border),
          _moneyRow('Total Aset', totalAssets, bold: true),
          const SizedBox(height: 14),
          const Text('KEWAJIBAN DAN MODAL', style: heading),
          _moneyRow('Total Utang', liabilities),
          _moneyRow('Modal Pemilik', equity),
          const Divider(color: _border),
          _moneyRow('Total Kewajiban + Modal', totalLE, bold: true),
          const Divider(color: _border),
          _moneyRow('Selisih Neraca', difference, bold: true),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color:
                  balanced ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              balanced
                  ? 'Neraca seimbang.'
                  : 'Neraca belum seimbang. Periksa kembali data aset, utang, dan modal.',
              style: TextStyle(
                color: balanced
                    ? const Color(0xFF1E7E34)
                    : const Color(0xFFB45309),
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Catatan: masukkan saldo aktual. Laba bersih laporan tidak otomatis ditambahkan ke kas atau modal.',
            style: TextStyle(color: _muted, fontSize: 10),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final periodBookings =
        widget.bookings.where((b) => _isInPeriod(b.createdAt)).toList();
    final confirmed = periodBookings.where((b) => b.countsAsRevenue).toList();

    final waiting =
        periodBookings.where((b) => ['menunggu_pembayaran', 'menunggu_konfirmasi'].contains(b.status)).length;
    final cancelled =
        periodBookings.where((b) => b.status == 'dibatalkan').length;
    final revenue = confirmed.fold<int>(0, (s, b) => s + b.totalAmount);
    final passengers = confirmed.fold<int>(0, (s, b) => s + b.passengerCount);

    final routeCounts = <String, int>{};
    for (final b in confirmed) {
      routeCounts[b.route] = (routeCounts[b.route] ?? 0) + b.passengerCount;
    }
    final popularRoutes = routeCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return _PageScroll(
      title: 'Laporan Keuangan & Penjualan',
      subtitle:
          'Pantau transaksi, pengeluaran, neraca, dan analisis penjualan TranexGo.',
      children: [
        // FILTER PERIODE
        _Card(
          child: Row(
            children: [
              const Icon(Icons.filter_alt_outlined, color: _purple),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Periode Laporan',
                  style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
                ),
              ),
              _periodButton(_selectedPeriod, _periods,
                  (v) => setState(() => _selectedPeriod = v),
                  underline: false),
            ],
          ),
        ),

        const SizedBox(height: 16),

        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('expenses').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _Card(
                  child: Text('Gagal memuat pengeluaran: ${snapshot.error}'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final expenses = snapshot.data!.docs
                .where((doc) => _isInPeriod(_ts(doc.data()['date'])))
                .toList();

            final totalExpenses = expenses.fold<int>(
                0, (sum, doc) => sum + _toInt(doc.data()['amount']));
            final netProfit = revenue - totalExpenses;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // RINGKASAN KEUANGAN
                _sectionTitle('Ringkasan Keuangan',
                    'Data berdasarkan periode yang dipilih.'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _statCard(
                        Icons.account_balance_wallet_outlined,
                        'Pendapatan',
                        _rupiah(revenue),
                        const Color(0xFF2878B8)),
                    _statCard(Icons.money_off_csred_outlined, 'Pengeluaran',
                        _rupiah(totalExpenses), const Color(0xFFD97706)),
                    _statCard(
                      Icons.trending_up_rounded,
                      'Laba Bersih',
                      _rupiah(netProfit),
                      netProfit >= 0 ? const Color(0xFF1E9E5A) : Colors.red,
                    ),
                    _statCard(Icons.confirmation_number_outlined, 'Pemesanan',
                        '${periodBookings.length}', _muted),
                  ],
                ),

                const SizedBox(height: 20),

                // RINGKASAN PENJUALAN
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle('Ringkasan Penjualan',
                          'Statistik pemesanan dan penumpang.'),
                      const SizedBox(height: 14),
                      _moneyRow('Pendapatan tiket', confirmed.fold<int>(0, (s,b) => s + b.totalFare)),
                      _moneyRow('Pendapatan biaya layanan', confirmed.fold<int>(0, (s,b) => s + b.serviceFee)),
                      _moneyRow('Total Pendapatan', revenue),
                      const Divider(color: _border),
                      _moneyRow('Jumlah Penumpang', passengers, money: false),
                      const Divider(color: _border),
                      _moneyRow('Menunggu Pembayaran', waiting, money: false),
                      const Divider(color: _border),
                      _moneyRow('Dibatalkan', cancelled, money: false),
                      const Divider(color: _border),
                      _moneyRow('Pemesanan Berhasil', confirmed.length,
                          bold: true, money: false),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // PENGELUARAN
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _sectionTitle('Pengeluaran Operasional',
                                'Catat biaya operasional TranexGo.'),
                          ),
                          ElevatedButton.icon(
                            onPressed: _addExpense,
                            icon: const Icon(Icons.add, size: 17),
                            label: const Text('Tambah'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _purple,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _moneyRow('Total Pengeluaran', totalExpenses, bold: true),
                      const Divider(color: _border),
                      if (expenses.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 15),
                          child: Center(
                            child: Text('Belum ada data pengeluaran.',
                                style: TextStyle(color: _muted)),
                          ),
                        )
                      else
                        ...expenses.map(_expenseTile),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // NERACA
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('finance_settings')
                      .doc('balance_sheet')
                      .snapshots(),
                  builder: (context, snap) =>
                      _balanceCard(snap.data?.data() ?? {}),
                ),

                const SizedBox(height: 20),

                // ANALISIS PENJUALAN
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle('Analisis Penjualan Tiket',
                          'Rute dengan jumlah penumpang terbanyak pada periode ini.'),
                      const SizedBox(height: 14),
                      if (popularRoutes.isEmpty)
                        const Text(
                          'Belum ada data penjualan untuk periode ini.',
                          style: TextStyle(color: _muted, fontSize: 12),
                        )
                      else
                        ..._routeBars(popularRoutes, 'penumpang'),
                      const Divider(color: _border),
                      const Text(
                        'Rekomendasi:',
                        style: TextStyle(
                            color: _ink,
                            fontWeight: FontWeight.w900,
                            fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        popularRoutes.isEmpty
                            ? 'Kumpulkan data pemesanan terlebih dahulu untuk mendapatkan rekomendasi penjualan.'
                            : 'Prioritaskan ketersediaan armada dan jadwal pada rute ${popularRoutes.first.key}. Evaluasi promosi dan kebutuhan penumpang pada rute lainnya.',
                        style: const TextStyle(
                            color: _muted, fontSize: 11, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Perjalanan
// ---------------------------------------------------------------------------

/// Sumber tunggal untuk urutan halte, tarif, dan model perjalanan TranexGo.
/// Tarif adalah per PASANGAN HALTE; trip adalah perjalanan fisik bus.
class TranexRouteData {
  static const padang = 'Padang';
  static const pariaman = 'Pariaman';
  static const tiku = 'Tiku';
  static const lubukBasung = 'Lubuk Basung';

  static const List<String> forward = [padang, pariaman, tiku, lubukBasung];
  static const List<String> backward = [lubukBasung, tiku, pariaman, padang];
  static const List<String> initialDepartures = [
    '06:00',
    '10:00',
    '14:00',
    '18:00'
  ];

  /// Tiga harga pertama sesuai permintaan terbaru; lainnya dari kode lama.
  /// Silakan pastikan kembali tiga tarif selain asal Padang sebelum digunakan.
  static const Map<String, int> initialFares = {
    'Padang|Pariaman': 20000,
    'Padang|Tiku': 25000,
    'Padang|Lubuk Basung': 30000,
    'Pariaman|Tiku': 10000,
    'Pariaman|Lubuk Basung': 15000,
    'Tiku|Lubuk Basung': 5000,
  };

  static String fareKey(String from, String to) {
    final i = forward.indexOf(from);
    final j = forward.indexOf(to);
    if (i < 0 || j < 0 || i == j) return '';
    return i < j ? '$from|$to' : '$to|$from';
  }

  static int fare(Map<String, int> fares, String from, String to) {
    final key = fareKey(from, to);
    if (key.isEmpty) return 0;
    return fares[key] ?? initialFares[key] ?? 0;
  }

  static Map<String, int> readFares(Map<String, dynamic>? document) {
    final result = Map<String, int>.from(initialFares);
    final raw = document?['prices'];
    if (raw is Map) {
      for (final key in initialFares.keys) {
        final value = raw[key];
        if (value is num && value > 0) result[key] = value.toInt();
      }
    }
    return result;
  }

  static String rupiah(int number) {
    final digits = number.toString();
    return 'Rp ${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';
  }

  static int? minutes(String time) {
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(time)) return null;
    final p = time.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  static String addMinutes(String start, int delta) {
    final value = ((minutes(start) ?? 0) + delta) % 1440;
    return '${(value ~/ 60).toString().padLeft(2, '0')}:${(value % 60).toString().padLeft(2, '0')}';
  }

  static List<String> directionStops(String origin) =>
      origin == padang ? forward : backward;

  static String routeCode(String origin, String departure) =>
      '${origin == padang ? 'PDG-LB' : 'LB-PDG'}-${departure.replaceAll(':', '')}';

  static final DocumentReference<Map<String, dynamic>> faresDocument =
      FirebaseFirestore.instance.collection('trips').doc('route_fares');
}

class TranexTrip {
  final String id;
  final String origin;
  final String destination;
  final String departureTime;
  final String status;
  final Map<String, String> stopTimes;

  const TranexTrip({
    required this.id,
    required this.origin,
    required this.destination,
    required this.departureTime,
    required this.status,
    required this.stopTimes,
  });

  factory TranexTrip.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final origin = (data['origin'] ?? '').toString();
    final times = <String, String>{};
    final savedTimes = data['stopTimes'];
    if (savedTimes is Map) {
      for (final city in TranexRouteData.forward) {
        if (savedTimes[city] is String)
          times[city] = savedTimes[city] as String;
      }
    }
    final start = (data['departureTime'] ?? '').toString();
    if (start.isNotEmpty) times.putIfAbsent(origin, () => start);
    return TranexTrip(
      id: doc.id,
      origin: origin,
      destination: (data['destination'] ?? '').toString(),
      departureTime: start,
      status: (data['status'] ?? 'nonaktif').toString(),
      stopTimes: times,
    );
  }

  List<String> get orderedStops => TranexRouteData.directionStops(origin);
  bool get correctTerminals =>
      (origin == TranexRouteData.padang &&
          destination == TranexRouteData.lubukBasung) ||
      (origin == TranexRouteData.lubukBasung &&
          destination == TranexRouteData.padang);

  /// Pastikan semua waktu halte ada dan berurutan di hari yang sama.
  /// Jadwal melewati tengah malam perlu model tanggal/hari tambahan.
  bool get hasCompleteStopTimes {
    if (!correctTerminals) return false;
    int? previous;
    for (final city in orderedStops) {
      final value = TranexRouteData.minutes(stopTimes[city] ?? '');
      if (value == null || (previous != null && value <= previous))
        return false;
      previous = value;
    }
    return stopTimes[origin] == departureTime;
  }

  bool travels(String from, String to) {
    if (!hasCompleteStopTimes || status != 'aktif') return false;
    final a = orderedStops.indexOf(from);
    final b = orderedStops.indexOf(to);
    return a >= 0 && b > a;
  }

  String? pickup(String city) => stopTimes[city];
  String? dropoff(String city) => stopTimes[city];

  String get routeTitle => '$origin → $destination';
}

/// Halaman Perjalanan di dalam AdminScreen.
/// Tetap menggunakan sidebar lama, tidak membuat Scaffold bersarang.
class _TripsPage extends StatefulWidget {
  const _TripsPage();

  @override
  State<_TripsPage> createState() => _TripsPageState();
}

class _TripsPageState extends State<_TripsPage> {
  final _search = TextEditingController();
  final _db = FirebaseFirestore.instance;
  late final _tripsStream = _db.collection('trips').snapshots();
  late final _faresStream = TranexRouteData.faresDocument.snapshots();
  String _filter = 'Semua';
  int _tab = 0;
  bool _working = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _panel(Widget child, {EdgeInsets padding = const EdgeInsets.all(18)}) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: _purple.withValues(alpha: .035),
              blurRadius: 16,
              offset: const Offset(0, 5))
        ],
      ),
      child: child,
    );
  }

  Widget _stat(String label, String value, IconData icon) => Container(
        width: 215,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: _border),
            borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: _softPurple, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: _purple)),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(label,
                    style: const TextStyle(fontSize: 11, color: _muted)),
                const SizedBox(height: 3),
                Text(value,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: _ink)),
              ])),
        ]),
      );

  InputDecoration _decoration(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  Future<void> _editTrip({TranexTrip? trip}) async {
    var origin = trip?.origin == TranexRouteData.lubukBasung
        ? TranexRouteData.lubukBasung
        : TranexRouteData.padang;
    var status = trip?.status == 'nonaktif' ? 'nonaktif' : 'aktif';
    var verified = false;
    var saving = false;
    final controllers = <String, TextEditingController>{};

    void fillTimes() {
      final cities = TranexRouteData.directionStops(origin);
      final referenceTime =
          trip?.origin == origin ? trip!.departureTime : '06:00';

      for (var i = 0; i < cities.length; i++) {
        final fallback = i == 0 ? referenceTime : '';
        final text =
            (trip?.origin == origin ? trip?.stopTimes[cities[i]] : null) ??
                fallback;
        (controllers[cities[i]] ??= TextEditingController()).text = text;
      }
    }

    fillTimes();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final cities = TranexRouteData.directionStops(origin);
          return AlertDialog(
            title: Text(
                trip == null ? 'Tambah perjalanan bus' : 'Edit perjalanan bus'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text(
                        'Satu baris = satu jadwal keberangkatan dari terminal awal ke terminal akhir.',
                        style: TextStyle(color: _muted, fontSize: 12)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: origin,
                      decoration: _decoration('Arah perjalanan'),
                      items: const [
                        DropdownMenuItem(
                            value: TranexRouteData.padang,
                            child: Text('Padang → Lubuk Basung')),
                        DropdownMenuItem(
                            value: TranexRouteData.lubukBasung,
                            child: Text('Lubuk Basung → Padang')),
                      ],
                      onChanged: saving
                          ? null
                          : (value) {
                              if (value == null || value == origin) return;
                              setDialogState(() {
                                origin = value;
                                verified = false;
                                fillTimes();
                              });
                            },
                    ),
                    const SizedBox(height: 16),
                    const Text('Waktu pada masing-masing halte (WIB)',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, color: _ink)),
                    const SizedBox(height: 5),
                    const Text(
                        'Isi waktu singgah sesuai jadwal operasional yang sebenarnya.',
                        style: TextStyle(color: _muted, fontSize: 11)),
                    const SizedBox(height: 10),
                    for (var i = 0; i < cities.length; i++) ...[
                      TextField(
                        key: ValueKey(cities[i]),
                        controller: controllers[cities[i]],
                        keyboardType: TextInputType.datetime,
                        decoration: _decoration('${i + 1}. ${cities[i]}',
                            hint: 'HH:mm'),
                      ),
                      const SizedBox(height: 10),
                    ],
                    DropdownButtonFormField<String>(
                      value: status,
                      decoration: _decoration('Status perjalanan'),
                      items: const [
                        DropdownMenuItem(
                            value: 'aktif',
                            child: Text('Aktif (tampil ke pelanggan)')),
                        DropdownMenuItem(
                            value: 'nonaktif', child: Text('Nonaktif')),
                      ],
                      onChanged: saving
                          ? null
                          : (value) =>
                              setDialogState(() => status = value ?? 'aktif'),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: verified,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text('Saya sudah memeriksa semua jam halte',
                          style: TextStyle(fontSize: 12)),
                      onChanged: saving
                          ? null
                          : (v) => setDialogState(() => verified = v ?? false),
                    ),
                  ])),
            ),
            actions: [
              TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Batal')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _purple),
                onPressed: saving
                    ? null
                    : () async {
                        final times = <String, String>{
                          for (final city in cities)
                            city: controllers[city]!.text.trim()
                        };
                        int? previous;
                        for (final city in cities) {
                          final minutes = TranexRouteData.minutes(times[city]!);
                          if (minutes == null ||
                              (previous != null && minutes <= previous)) {
                            _showMessage(
                                'Periksa jam $city: harus HH:mm dan berurutan dalam hari yang sama.');
                            return;
                          }
                          previous = minutes;
                        }
                        if (!verified) {
                          _showMessage(
                              'Centang verifikasi jam halte terlebih dahulu.');
                          return;
                        }
                        setDialogState(() => saving = true);
                        try {
                          final collection = _db.collection('trips');
                          final start = times[origin]!;
                          final duplicates = await collection
                              .where('origin', isEqualTo: origin)
                              .where('departureTime', isEqualTo: start)
                              .get();
                          if (duplicates.docs.any((doc) =>
                              doc.id != trip?.id &&
                              doc.data()['destination'] == cities.last)) {
                            _showMessage(
                                'Jadwal $origin pukul $start sudah ada.');
                            setDialogState(() => saving = false);
                            return;
                          }
                          final faresDoc =
                              await TranexRouteData.faresDocument.get();
                          final prices =
                              TranexRouteData.readFares(faresDoc.data());
                          final payload = <String, dynamic>{
                            'routeCode':
                                TranexRouteData.routeCode(origin, start),
                            'origin': origin,
                            'destination': cities.last,
                            'departureTime': start,
                            'arrivalTime': times[cities.last],
                            'stopTimes': times,
                            'ticketPrice': TranexRouteData.fare(
                                prices, origin, cities.last),
                            'status': status,
                            'scheduleType': 'daily',
                            'updatedAt': FieldValue.serverTimestamp(),
                          };
                          if (trip == null) {
                            payload['createdAt'] = FieldValue.serverTimestamp();
                            await collection.add(payload);
                          } else {
                            await collection.doc(trip.id).update(payload);
                          }
                          if (!dialogContext.mounted) return;
                          Navigator.pop(dialogContext);
                          _showMessage('Jadwal berhasil disimpan.');
                        } catch (e) {
                          _showMessage('Gagal menyimpan: $e');
                          if (dialogContext.mounted)
                            setDialogState(() => saving = false);
                        }
                      },
                child: Text(saving ? 'Menyimpan...' : 'Simpan perjalanan'),
              ),
            ],
          );
        },
      ),
    );
    // Controller dialog tidak langsung dibuang agar animasi penutupan selesai.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  /// Lengkapi 8 bus harian dengan offset HALTE yang telah diverifikasi admin.
  /// Memperbarui dokumen lama (jika ada) agar tidak menambah 8 duplikat.
  Future<void> _seedDailyTrips() async {
    final leg1 = TextEditingController();
    final leg2 = TextEditingController();
    final leg3 = TextEditingController();
    var confirmed = false;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
                title: const Text('Atur 8 perjalanan harian'),
                content: SizedBox(
                    width: 450,
                    child: SingleChildScrollView(
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          const Text(
                              '4 keberangkatan per arah: 06:00, 10:00, 14:00, dan 18:00 WIB.'),
                          const SizedBox(height: 12),
                          const Text(
                              'Isi durasi perjalanan ANTAR halte sesuai data operasional. Durasi balik sementara menggunakan durasi yang sama dalam urutan terbalik; edit tiap jadwal jika berbeda.',
                              style: TextStyle(color: _muted, fontSize: 12)),
                          const SizedBox(height: 16),
                          TextField(
                              controller: leg1,
                              keyboardType: TextInputType.number,
                              decoration:
                                  _decoration('Padang → Pariaman (menit)')),
                          const SizedBox(height: 12),
                          TextField(
                              controller: leg2,
                              keyboardType: TextInputType.number,
                              decoration:
                                  _decoration('Pariaman → Tiku (menit)')),
                          const SizedBox(height: 12),
                          TextField(
                              controller: leg3,
                              keyboardType: TextInputType.number,
                              decoration:
                                  _decoration('Tiku → Lubuk Basung (menit)')),
                          const SizedBox(height: 10),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: confirmed,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text(
                                'Durasi halte sudah saya verifikasi; perjalanan boleh aktif untuk pelanggan.',
                                style: TextStyle(fontSize: 12)),
                            onChanged: (value) =>
                                setLocal(() => confirmed = value ?? false),
                          ),
                        ]))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Batal')),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: _purple),
                    onPressed: () {
                      final values = [leg1, leg2, leg3]
                          .map((v) => int.tryParse(v.text.trim()) ?? 0)
                          .toList();
                      if (values.any((v) => v <= 0) ||
                          values.reduce((a, b) => a + b) > 300) {
                        _showMessage(
                            'Durasi harus angka positif, total maksimal 300 menit.');
                        return;
                      }
                      if (!confirmed) {
                        _showMessage('Konfirmasi durasi halte dahulu.');
                        return;
                      }
                      Navigator.pop(ctx, true);
                    },
                    child: const Text('Terapkan 8 jadwal'),
                  ),
                ],
              )),
    );
    final durations = [
      int.tryParse(leg1.text.trim()) ?? 0,
      int.tryParse(leg2.text.trim()) ?? 0,
      int.tryParse(leg3.text.trim()) ?? 0
    ];
    await Future<void>.delayed(const Duration(milliseconds: 250));
    leg1.dispose();
    leg2.dispose();
    leg3.dispose();
    if (!mounted || go != true || _working) return;
    setState(() => _working = true);
    try {
      final collection = _db.collection('trips');
      final oldDocs = await collection.get();
      final oldFares = await TranexRouteData.faresDocument.get();
      final prices = TranexRouteData.readFares(oldFares.data());
      final batch = _db.batch();
      var updated = 0, added = 0, duplicate = 0;
      for (final origin in [
        TranexRouteData.padang,
        TranexRouteData.lubukBasung
      ]) {
        final stops = TranexRouteData.directionStops(origin);
        final legs = origin == TranexRouteData.padang
            ? durations
            : durations.reversed.toList();
        for (final start in TranexRouteData.initialDepartures) {
          var elapsed = 0;
          final stopTimes = <String, String>{stops.first: start};
          for (var i = 1; i < stops.length; i++) {
            elapsed += legs[i - 1];
            stopTimes[stops[i]] = TranexRouteData.addMinutes(start, elapsed);
          }
          // Saat ada jadwal setelah tengah malam, model perlu dayOffset.
          if ((TranexRouteData.minutes(start) ?? 0) + elapsed >= 1440) {
            throw StateError(
                'Ada perjalanan melampaui tengah malam. Kurangi jam akhir atau tambahkan dayOffset.');
          }
          final matches = oldDocs.docs
              .where((doc) =>
                  doc.data()['origin'] == origin &&
                  doc.data()['destination'] == stops.last &&
                  doc.data()['departureTime'] == start)
              .toList();
          if (matches.length > 1) {
            duplicate += matches.length - 1;
            continue;
          }
          if (matches.isNotEmpty &&
              TranexTrip.fromDocument(matches.first).hasCompleteStopTimes)
            continue;
          final ref = matches.isEmpty
              ? collection.doc(TranexRouteData.routeCode(origin, start))
              : matches.first.reference;
          final data = <String, dynamic>{
            'routeCode': TranexRouteData.routeCode(origin, start),
            'origin': origin,
            'destination': stops.last,
            'departureTime': start,
            'arrivalTime': stopTimes[stops.last],
            'stopTimes': stopTimes,
            'ticketPrice': TranexRouteData.fare(prices, origin, stops.last),
            'status': 'aktif',
            'scheduleType': 'daily',
            'updatedAt': FieldValue.serverTimestamp(),
          };
          if (matches.isEmpty) {
            data['createdAt'] = FieldValue.serverTimestamp();
            added++;
          } else {
            updated++;
          }
          batch.set(ref, data, SetOptions(merge: true));
        }
      }
      await batch.commit();
      _showMessage(
          '$added baru, $updated diperbarui.${duplicate > 0 ? ' $duplicate duplikat lama perlu ditinjau.' : ''}');
    } catch (e) {
      _showMessage('Gagal menerapkan jadwal: $e');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _deleteTrip(TranexTrip trip) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Nonaktifkan jadwal?'),
              content: Text(
                  'Jadwal ${trip.routeTitle} ${trip.departureTime} tidak akan tampil kepada pelanggan. Data lama tetap tersimpan.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Batal')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Nonaktifkan')),
              ],
            ));
    if (yes != true) return;
    try {
      await _db.collection('trips').doc(trip.id).update(
          {'status': 'nonaktif', 'updatedAt': FieldValue.serverTimestamp()});
      _showMessage('Jadwal dinonaktifkan.');
    } catch (e) {
      _showMessage('Gagal menonaktifkan: $e');
    }
  }

  Future<void> _editFares(Map<String, int> current) async {
    final ctrls = <String, TextEditingController>{
      for (final key in TranexRouteData.initialFares.keys)
        key: TextEditingController(
            text: '${current[key] ?? TranexRouteData.initialFares[key] ?? 0}'),
    };
    var saving = false;
    await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialog) => AlertDialog(
                  title: const Text('Ubah tarif antarhalte'),
                  content: SizedBox(
                      width: 450,
                      child: SingleChildScrollView(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text(
                            'Perubahan berlaku untuk dua arah. Enam pasangan menghasilkan 12 pilihan tarif.',
                            style: TextStyle(color: _muted, fontSize: 12)),
                        const SizedBox(height: 16),
                        for (final key
                            in TranexRouteData.initialFares.keys) ...[
                          TextField(
                              controller: ctrls[key],
                              keyboardType: TextInputType.number,
                              decoration: _decoration(
                                  key.replaceAll('|', ' ↔ ') + ' (Rp)')),
                          const SizedBox(height: 12),
                        ],
                      ]))),
                  actions: [
                    TextButton(
                        onPressed: saving ? null : () => Navigator.pop(ctx),
                        child: const Text('Batal')),
                    FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: _purple),
                        onPressed: saving
                            ? null
                            : () async {
                                final updated = <String, int>{};
                                for (final e in ctrls.entries) {
                                  final amount =
                                      int.tryParse(e.value.text.trim()) ?? 0;
                                  if (amount <= 0) {
                                    _showMessage(
                                        'Semua harga harus angka lebih dari 0.');
                                    return;
                                  }
                                  updated[e.key] = amount;
                                }
                                setDialog(() => saving = true);
                                try {
                                  await TranexRouteData.faresDocument.set({
                                    'documentType': 'route_fares',
                                    'prices': updated,
                                    'updatedAt': FieldValue.serverTimestamp(),
                                    'updatedBy':
                                        FirebaseAuth.instance.currentUser?.uid,
                                  }, SetOptions(merge: true));
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  _showMessage(
                                      'Tarif tersimpan untuk 12 kombinasi rute.');
                                } catch (e) {
                                  _showMessage('Gagal menyimpan tarif: $e');
                                  if (ctx.mounted)
                                    setDialog(() => saving = false);
                                }
                              },
                        child: Text(
                            saving ? 'Menyimpan...' : 'Simpan semua tarif')),
                  ],
                )));
    await Future<void>.delayed(const Duration(milliseconds: 250));
    for (final controller in ctrls.values) {
      controller.dispose();
    }
  }

  Widget _schedulesPanel(List<TranexTrip> trips) {
    final query = _search.text.trim().toLowerCase();
    final filtered = trips.where((trip) {
      if (_filter == 'Padang' && trip.origin != TranexRouteData.padang)
        return false;
      if (_filter == 'Lubuk Basung' &&
          trip.origin != TranexRouteData.lubukBasung) return false;
      return query.isEmpty ||
          '${trip.origin} ${trip.destination} ${trip.departureTime} ${trip.id}'
              .toLowerCase()
              .contains(query);
    }).toList()
      ..sort((a, b) {
        final dir = a.origin.compareTo(b.origin);
        return dir == 0 ? a.departureTime.compareTo(b.departureTime) : dir;
      });
    return Column(children: [
      _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Daftar perjalanan fisik bus',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w900, color: _ink)),
        const SizedBox(height: 5),
        const Text(
            'Delapan jadwal utama, lengkap dengan waktu naik dan turun di halte.',
            style: TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(height: 16),
        Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                  width: 290,
                  child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Cari bus, waktu atau arah...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: _bg,
                        isDense: true,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ))),
              SizedBox(
                  width: 170,
                  child: DropdownButtonFormField<String>(
                    value: _filter,
                    decoration: _decoration('Filter arah'),
                    items: const ['Semua', 'Padang', 'Lubuk Basung']
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) => setState(() => _filter = v ?? 'Semua'),
                  )),
              OutlinedButton.icon(
                  onPressed: _working ? null : _seedDailyTrips,
                  icon: const Icon(Icons.auto_fix_high_rounded, size: 17),
                  label: Text(_working ? 'Menyimpan...' : 'Isi 8 Jadwal')),
              FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: _purple),
                  onPressed: () => _editTrip(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah')),
            ]),
      ])),
      const SizedBox(height: 14),
      _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
              child: Text('Data Jadwal Perjalanan',
                  style: TextStyle(fontWeight: FontWeight.w900, color: _ink))),
          Text('${filtered.length} perjalanan',
              style: const TextStyle(color: _muted, fontSize: 12)),
        ]),
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                  child: Text('Belum ada jadwal. Gunakan Isi 8 Jadwal.',
                      style: TextStyle(color: _muted))))
        else
          SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 22,
                horizontalMargin: 12,
                headingRowColor: WidgetStateProperty.all(_softPurple),
                headingTextStyle:
                    const TextStyle(color: _ink, fontWeight: FontWeight.w800),
                columns: const [
                  DataColumn(label: Text('Kode Jadwal')),
                  DataColumn(label: Text('Perjalanan Bus')),
                  DataColumn(label: Text('Terminal Awal')),
                  DataColumn(label: Text('Singgah 1')),
                  DataColumn(label: Text('Singgah 2')),
                  DataColumn(label: Text('Terminal Akhir')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Aksi')),
                ],
                rows: [
                  for (final t in filtered)
                    DataRow(cells: [
                      DataCell(Text(
                          TranexRouteData.routeCode(t.origin, t.departureTime),
                          style: const TextStyle(fontSize: 11))),
                      DataCell(Text(t.routeTitle,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 12))),
                      DataCell(Text('${t.departureTime} WIB')),
                      DataCell(Text(
                          '${t.orderedStops[1]}\n${t.stopTimes[t.orderedStops[1]] ?? 'Belum diatur'}')),
                      DataCell(Text(
                          '${t.orderedStops[2]}\n${t.stopTimes[t.orderedStops[2]] ?? 'Belum diatur'}')),
                      DataCell(
                          Text('${t.stopTimes[t.destination] ?? '-'} WIB')),
                      DataCell(Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                            color: t.status == 'aktif' && t.hasCompleteStopTimes
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(20)),
                        child: Text(
                            !t.hasCompleteStopTimes
                                ? 'Perlu jam halte'
                                : t.status == 'aktif'
                                    ? 'Aktif'
                                    : 'Nonaktif',
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w700)),
                      )),
                      DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                            onPressed: () => _editTrip(trip: t),
                            icon: const Icon(Icons.edit_outlined,
                                color: _purple, size: 20),
                            tooltip: 'Edit waktu halte'),
                        IconButton(
                            onPressed: () => _deleteTrip(t),
                            icon: const Icon(Icons.block_outlined,
                                color: _muted, size: 20),
                            tooltip: 'Nonaktifkan jadwal'),
                      ])),
                    ])
                ],
              )),
      ])),
    ]);
  }

  Widget _faresPanel(Map<String, int> fares, bool saved) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Matriks Harga Tiket',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: _ink)),
                SizedBox(height: 5),
                Text(
                    'Baris = kota naik, kolom = kota turun. Seluruh 12 kombinasi tersedia.',
                    style: TextStyle(fontSize: 12, color: _muted)),
              ])),
          FilledButton.icon(
              onPressed: () => _editFares(fares),
              style: FilledButton.styleFrom(backgroundColor: _purple),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Atur Harga')),
        ]),
        if (!saved)
          const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                  'Harga masih menggunakan nilai awal dari kode. Simpan tarif untuk mengaktifkan pengaturan pusat.',
                  style: TextStyle(color: Color(0xFFB45309), fontSize: 12))),
        const SizedBox(height: 18),
        SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 28,
              headingRowColor: WidgetStateProperty.all(_softPurple),
              columns: [
                const DataColumn(label: Text('Naik ↓ / Turun →')),
                for (final city in TranexRouteData.forward)
                  DataColumn(label: Text(city))
              ],
              rows: [
                for (final from in TranexRouteData.forward)
                  DataRow(cells: [
                    DataCell(Text(from,
                        style: const TextStyle(fontWeight: FontWeight.w800))),
                    for (final to in TranexRouteData.forward)
                      DataCell(Text(
                          from == to
                              ? '—'
                              : TranexRouteData.rupiah(
                                  TranexRouteData.fare(fares, from, to)),
                          style: TextStyle(
                              color: from == to ? _muted : _ink,
                              fontWeight: from == to
                                  ? FontWeight.normal
                                  : FontWeight.w700))),
                  ])
              ],
            )),
        const SizedBox(height: 12),
        const Text(
            'Tarif dua arah sama; tidak ada tiket untuk kota asal dan tujuan yang sama.',
            style: TextStyle(color: _muted, fontSize: 11)),
      ])),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _tripsStream,
      builder: (context, tripSnap) {
        final trips = (tripSnap.data?.docs ?? [])
            .where((doc) => doc.id != 'route_fares')
            .map(TranexTrip.fromDocument)
            .where((t) => t.correctTerminals)
            .toList();
        final ready = trips
            .where((t) => t.status == 'aktif' && t.hasCompleteStopTimes)
            .length;
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _faresStream,
          builder: (context, fareSnap) {
            final fares = TranexRouteData.readFares(fareSnap.data?.data());
            return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1140),
                  child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
                      children: [
                        const Text('Perjalanan',
                            style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w900,
                                color: _ink)),
                        const SizedBox(height: 5),
                        const Text(
                            'Kelola perjalanan bus, waktu singgah, dan harga tiket TranexGo.',
                            style: TextStyle(color: _muted, fontSize: 12)),
                        const SizedBox(height: 19),
                        Wrap(spacing: 12, runSpacing: 12, children: [
                          _stat(
                              'Jadwal bus',
                              tripSnap.hasData ? '${trips.length} / hari' : '—',
                              Icons.directions_bus_rounded),
                          _stat(
                              'Jadwal siap tayang',
                              tripSnap.hasData ? '$ready' : '—',
                              Icons.check_circle_outline),
                          _stat('Arah perjalanan', '2 arah', Icons.swap_horiz),
                          _stat('Pilihan tiket', '12 rute',
                              Icons.confirmation_number_outlined),
                        ]),
                        const SizedBox(height: 16),
                        _panel(Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.info_outline, color: _purple),
                              const SizedBox(width: 10),
                              const Expanded(
                                  child: Text(
                                      'Satu jadwal bus dapat melayani banyak pasangan halte. Contoh: bus Padang → Lubuk Basung juga dapat mengangkut penumpang Padang → Tiku dan Pariaman → Lubuk Basung.',
                                      style: TextStyle(
                                          fontSize: 12,
                                          height: 1.5,
                                          color: _ink))),
                            ])),
                        const SizedBox(height: 18),
                        Wrap(spacing: 8, children: [
                          ChoiceChip(
                              label: const Text('Jadwal Bus'),
                              selected: _tab == 0,
                              onSelected: (_) => setState(() => _tab = 0)),
                          ChoiceChip(
                              label: const Text('Harga Tiket (12 Rute)'),
                              selected: _tab == 1,
                              onSelected: (_) => setState(() => _tab = 1)),
                        ]),
                        const SizedBox(height: 14),
                        if (fareSnap.hasError) ...[
                          _panel(Text(
                              'Tarif belum dapat dibaca: ${fareSnap.error}. Periksa izin trips/route_fares. Jadwal tetap dapat dilihat.',
                              style: const TextStyle(
                                  color: _muted, fontSize: 12))),
                          const SizedBox(height: 14),
                        ],
                        if (_tab == 0) ...[
                          if (tripSnap.hasError)
                            _panel(Text(
                                'Gagal memuat jadwal: ${tripSnap.error}',
                                style: const TextStyle(color: _muted)))
                          else if (!tripSnap.hasData)
                            const Center(child: CircularProgressIndicator())
                          else
                            _schedulesPanel(trips),
                        ] else ...[
                          if (fareSnap.hasError)
                            _panel(const Text(
                                'Pengubahan tarif ditahan sampai data tarif dapat dibaca. Periksa Firestore Rules.',
                                style: TextStyle(color: _muted)))
                          else if (!fareSnap.hasData)
                            const Center(child: CircularProgressIndicator())
                          else
                            _faresPanel(fares, fareSnap.data?.exists == true),
                        ],
                      ]),
                ));
          },
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Learning Analytics
// ---------------------------------------------------------------------------

class _LearningAnalyticsPage extends StatefulWidget {
  final List<_Booking> bookings;

  const _LearningAnalyticsPage({required this.bookings});

  @override
  State<_LearningAnalyticsPage> createState() => _LearningAnalyticsPageState();
}

class _LearningAnalyticsPageState extends State<_LearningAnalyticsPage> {
  String _selectedPeriod = 'Semua';

  bool _isInPeriod(DateTime? date) {
    if (_selectedPeriod == 'Semua') return true;
    if (date == null) return false;

    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 'Harian':
        return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      case 'Mingguan':
        final start = DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: now.weekday - 1));
        return !date.isBefore(start) &&
            date.isBefore(start.add(const Duration(days: 7)));
      case 'Bulanan':
        return date.year == now.year && date.month == now.month;
      case 'Tahunan':
        return date.year == now.year;
      default:
        return true;
    }
  }

  Widget _analyticsCard(
      IconData icon, String title, String value, String description) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _purple, size: 25),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
                color: _ink, fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(description,
              style: const TextStyle(color: _muted, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _activityRow(String title, int value, int total, Color color) {
    return _ProgressRow(
      left: title,
      right: '$value',
      progress: total == 0 ? 0.0 : value / total,
      color: color,
      height: 8,
      rightStyle: const TextStyle(color: _ink, fontWeight: FontWeight.w800),
    );
  }

  Widget _titledCard(String title, List<Widget> children, {String? subtitle}) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
                color: _ink, fontSize: 16, fontWeight: FontWeight.w900),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 5),
            Text(subtitle, style: const TextStyle(color: _muted, fontSize: 11)),
          ],
          SizedBox(height: subtitle == null ? 16 : 15),
          ...children,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookings = widget.bookings;
    final totalBookings = bookings.length;
    final totalPassengers =
        bookings.fold<int>(0, (s, b) => s + b.passengerCount);
    final successful = bookings.where((b) => b.countsAsRevenue).length;
    final waiting =
        bookings.where((b) => ['menunggu_pembayaran', 'menunggu_konfirmasi'].contains(b.status)).length;
    final cancelled = bookings.where((b) => b.status == 'dibatalkan').length;

    final routeCounts = <String, int>{};
    for (final b in bookings) {
      routeCounts[b.route] = (routeCounts[b.route] ?? 0) + 1;
    }
    final popularRoutes = routeCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return _PageScroll(
      title: 'Learning Analytics',
      subtitle: 'Analisis aktivitas dan penggunaan sistem TranexGo.',
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Periode Aktivitas',
                style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
              ),
            ),
            _periodButton(
              _selectedPeriod,
              const ['Semua', 'Harian', 'Mingguan', 'Bulanan', 'Tahunan'],
              (v) => setState(() => _selectedPeriod = v),
            ),
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('user_activity')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text('Gagal memuat aktivitas: ${snapshot.error}');
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final activities = snapshot.data!.docs
                .where((doc) => _isInPeriod(_ts(doc.data()['createdAt'])))
                .toList();

            int countEvent(String event) =>
                activities.where((d) => d.data()['eventType'] == event).length;

            final visits = countEvent('app_open');
            final searches = countEvent('trip_search');
            final continues = countEvent('booking_continue');

            final activeUsers = activities
                .map((d) => d.data()['userId'])
                .whereType<String>()
                .toSet()
                .length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _analyticsCard(Icons.people_alt_outlined, 'Pengguna Aktif',
                        '$activeUsers', 'Pengguna unik pada periode ini'),
                    _analyticsCard(Icons.login, 'Kunjungan Aplikasi', '$visits',
                        'Jumlah aplikasi dibuka'),
                    _analyticsCard(Icons.search, 'Pencarian Jadwal',
                        '$searches', 'Jumlah pencarian jadwal'),
                    _analyticsCard(
                        Icons.confirmation_number_outlined,
                        'Lanjut Pemesanan',
                        '$continues',
                        'Jumlah lanjut pemesanan'),
                  ],
                ),
                const SizedBox(height: 20),
                _titledCard('Ringkasan Aktivitas Pengguna', [
                  _activityRow('Membuka Aplikasi', visits, activities.length,
                      const Color(0xFF2563EB)),
                  _activityRow('Mencari Jadwal', searches, activities.length,
                      const Color(0xFFD97706)),
                  _activityRow('Melanjutkan Pemesanan', continues,
                      activities.length, const Color(0xFF16A34A)),
                ]),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('users').snapshots(),
          builder: (context, snapshot) {
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _analyticsCard(
                    Icons.people,
                    'Total Pengguna Terdaftar',
                    '${snapshot.data?.docs.length ?? 0}',
                    'Seluruh akun pengguna'),
                _analyticsCard(Icons.confirmation_number, 'Total Pemesanan',
                    '$totalBookings', 'Seluruh data pemesanan'),
                _analyticsCard(Icons.groups, 'Total Penumpang',
                    '$totalPassengers', 'Penumpang dari pemesanan'),
                _analyticsCard(Icons.check_circle_outline, 'Pemesanan Berhasil',
                    '$successful', 'Pembayaran terverifikasi'),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        _titledCard('Status Aktivitas Pemesanan', [
          _activityRow('Menunggu Pembayaran', waiting, totalBookings,
              const Color(0xFFD97706)),
          _activityRow(
              'Berhasil', successful, totalBookings, const Color(0xFF16A34A)),
          _activityRow('Dibatalkan', cancelled, totalBookings, Colors.red),
        ]),
        const SizedBox(height: 20),
        _titledCard(
          'Rute Paling Banyak Digunakan',
          [
            if (popularRoutes.isEmpty)
              const Text('Belum ada aktivitas pemesanan.',
                  style: TextStyle(color: _muted))
            else
              ..._routeBars(popularRoutes, 'pemesanan'),
          ],
          subtitle: 'Berdasarkan jumlah pemesanan setiap rute.',
        ),
        const SizedBox(height: 20),
        const _Card(
          child: Text(
            'Data aktivitas diambil dari koleksi user_activity. '
            'Pengguna aktif dihitung berdasarkan userId unik pada '
            'periode yang dipilih. Data pemesanan dan rute menampilkan '
            'seluruh data pemesanan.',
            style: TextStyle(color: _muted, fontSize: 12, height: 1.5),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Pengaturan
// ---------------------------------------------------------------------------

class _SettingsPage extends StatelessWidget {
  const _SettingsPage();

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';

    return _PageScroll(
      title: 'Pengaturan',
      subtitle: 'Atur akun administrator TranexGo.',
      children: [
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Akun Admin',
                style: TextStyle(
                    color: _ink, fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _detailRow('Email', email),
              _detailRow('Role', 'Administrator'),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                icon: const Icon(Icons.lock_reset_rounded, size: 18),
                label: const Text('Kirim email reset password'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _purple,
                  side: const BorderSide(color: Color(0xFFDBEAFE)),
                ),
                onPressed: email.isEmpty
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          await FirebaseAuth.instance
                              .sendPasswordResetEmail(email: email);
                          _snack(messenger, 'Email reset dikirim ke $email.');
                        } catch (e) {
                          _snack(messenger, 'Gagal mengirim: $e');
                        }
                      },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
