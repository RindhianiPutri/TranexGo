import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'passenger_details_screen.dart';
import 'admin_screen.dart' show TranexRouteData, TranexTrip;
import 'tickets_screen.dart';
import 'account_screen.dart';
import '../widgets/app_background.dart';
import '../widgets/live_information_panel.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();

    // Catat kunjungan saat halaman Beranda dibuka.
    _recordUserActivity('app_open');
  }

  Future<void> _recordUserActivity(
    String eventType, {
    Map<String, dynamic> details = const {},
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      await FirebaseFirestore.instance.collection('user_activity').add({
        'userId': user.uid,
        'userEmail': user.email ?? '',
        'eventType': eventType,
        'details': details,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Gagal mencatat aktivitas: $e');
    }
  }

  // Tema biru-putih TranexGo
  static const Color _purple = Color(0xFF17365D);
  static const Color _purpleDark = Color(0xFF17365D);
  static const Color _blue = Color(0xFF2878B8);
  static const Color _ink = Color(0xFF172B4D);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _softPurple = Color(0xFFEFF6FF);
  static const Color _softBlue = Color(0xFFF1F7FC);

  final List<String> _cities = [
    'Padang',
    'Pariaman',
    'Tiku',
    'Lubuk Basung',
  ];

  String _origin = 'Padang';
  String _destination = 'Lubuk Basung';

  DateTime _selectedDate = DateTime.now().toUtc().add(const Duration(hours: 7));
  int _passengers = 1;
  int _selectedTab = 0;
  String? _expandedTime;

  User? get _user => FirebaseAuth.instance.currentUser;

  String get _displayName {
    final name = _user?.displayName?.trim();

    if (name != null && name.isNotEmpty) {
      return name.split(' ').first;
    }

    final email = _user?.email;

    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }

    return 'Pelanggan';
  }

  bool _isFuturePickup(String time) {
    final mins = TranexRouteData.minutes(time);
    if (mins == null) return false;
    // WIB independent of browser timezone.
    final departure = DateTime.utc(_selectedDate.year, _selectedDate.month,
        _selectedDate.day).add(Duration(minutes: mins - 420));
    return departure.isAfter(DateTime.now().toUtc());
  }

  String _formatDate(DateTime date) {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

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

    return '${days[date.weekday - 1]}, ${date.day} '
        '${months[date.month - 1]} ${date.year}';
  }

  String _formatRupiah(int amount) {
    final formatted = amount.toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (match) => '${match[1]}.',
        );

    return 'Rp$formatted';
  }

  Future<void> _selectDate() async {
    final today = DateTime.now().toUtc().add(const Duration(hours: 7));
    final todayOnly = DateTime(today.year, today.month, today.day);

    final picked = await showDatePicker(
      context: context,
      initialDate:
          _selectedDate.isBefore(todayOnly) ? todayOnly : _selectedDate,
      firstDate: todayOnly,
      lastDate: todayOnly.add(const Duration(days: 90)),
      helpText: 'Pilih tanggal perjalanan',
      cancelText: 'Batal',
      confirmText: 'Pilih tanggal',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _purple,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: _ink,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _expandedTime = null;
      });
    }
  }

  void _swapCities() {
    setState(() {
      final previous = _origin;
      _origin = _destination;
      _destination = previous;
      _expandedTime = null;
    });
  }

  Future<void> _openMaps({required bool directions}) async {
    final Uri uri;

    if (directions) {
      uri = Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'origin': '$_origin, Sumatera Barat',
        'destination': '$_destination, Sumatera Barat',
        'travelmode': 'driving',
      });
    } else {
      uri = Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': '$_destination, Sumatera Barat',
      });
    }

    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);

    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka Google Maps.')),
      );
    }
  }

  void _selectTab(int index) {
    setState(() {
      _selectedTab = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: _selectedTab == 0
                      ? _buildHomeContent()
                      : _selectedTab == 1
                          ? TicketsScreen(
                              key: const ValueKey('tickets'),
                              onFindTrip: () => _selectTab(0),
                            )
                          : AccountScreen(
                              key: const ValueKey('account'),
                            ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  // HEADER BERANDA: TANPA IKON LOGOUT

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(21, 15, 19, 12),
      child: Row(
        children: [
          Container(
            width: 47,
            height: 47,
            decoration: BoxDecoration(
              color: _purple,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: _purple.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.directions_bus_filled_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TranexGo',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.7,
                    color: _ink,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Perjalanan Lebih Mudah, Hidup Lebih Dekat.',
                  style: TextStyle(
                    fontSize: 10,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // BERANDA

  late final _fareStream = TranexRouteData.faresDocument.snapshots();
  late final _tripStream = FirebaseFirestore.instance.collection('trips')
      .where('status', isEqualTo: 'aktif').snapshots();

  Widget _buildHomeContent() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _fareStream,
      builder: (context, fareSnapshot) {
        if (fareSnapshot.hasError) return const Center(child: Text('Gagal memuat tarif perjalanan.'));
        if (!fareSnapshot.hasData) return const Center(child: CircularProgressIndicator());
        final fares = TranexRouteData.readFares(fareSnapshot.data!.data());
        final fare = TranexRouteData.fare(fares, _origin, _destination);
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _tripStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('Gagal memuat jadwal perjalanan.'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final candidates = snapshot.data!.docs.map(TranexTrip.fromDocument)
                .where((t) => t.travels(_origin, _destination) && _isFuturePickup(t.pickup(_origin)!)).toList();
            final counts = <String, int>{};
            for (final t in candidates) {
              final key = TranexRouteData.routeCode(t.origin, t.departureTime);
              counts[key] = (counts[key] ?? 0) + 1;
            }
            // Jangan menawarkan jadwal ganda yang belum diselesaikan admin.
            final schedules = candidates.where((t) => counts[TranexRouteData.routeCode(t.origin, t.departureTime)] == 1).toList()
                ..sort((a,b) => a.pickup(_origin)!.compareTo(b.pickup(_origin)!));
            return _homeLayout(fare, schedules, fares);
          },
        );
      },
    );
  }

  Widget _homeLayout(int fare, List<TranexTrip> schedules, Map<String, int> fares) {
    return SingleChildScrollView(
      key: const ValueKey('home'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeBanner(),
              const SizedBox(height: 14),
              _buildSearchCard(fare),
              const SizedBox(height: 27),
              _buildScheduleHeading(schedules.length),
              const SizedBox(height: 14),
              _buildSchedules(schedules, fare),
              const SizedBox(height: 16),
              const LiveInformationPanel(),
              const SizedBox(height: 20),
              _buildRouteInformation(),
              const SizedBox(height: 14),
              _buildFareList(fares),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFareList(Map<String, int> fares) {
    return Container(
      decoration: BoxDecoration(color: Colors.white,
        borderRadius: BorderRadius.circular(18), border: Border.all(color: _border)),
      child: ExpansionTile(
        leading: const Icon(Icons.payments_outlined, color: _purple),
        title: const Text('Daftar Harga Tiket', style: TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 14)),
        subtitle: const Text('12 pilihan rute • tarif per orang', style: TextStyle(color: _muted, fontSize: 11)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          for (final direction in [TranexRouteData.forward, TranexRouteData.backward]) ...[
            Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text('Arah ${direction.last}', style: const TextStyle(color: _purple, fontWeight: FontWeight.w800, fontSize: 12)))),
            for (var i = 0; i < direction.length - 1; i++)
              for (var j = i + 1; j < direction.length; j++)
                Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
                  Expanded(child: Text('${direction[i]} → ${direction[j]}', style: const TextStyle(color: _ink, fontSize: 12))),
                  Text(_formatRupiah(TranexRouteData.fare(fares, direction[i], direction[j])), style: const TextStyle(color: _purple, fontWeight: FontWeight.w800, fontSize: 12)),
                ])),
          ],
          const Padding(padding: EdgeInsets.only(top: 8), child: Text('Belum termasuk biaya layanan Rp2.000/orang pada ringkasan pesanan.', style: TextStyle(color: _muted, fontSize: 11))),
        ],
      ),
    );
  }

  Widget _buildWelcomeBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(21, 22, 18, 22),
      decoration: BoxDecoration(
        color: const Color(0xFF17365D),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17365D).withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -5,
            top: -17,
            child: Icon(
              Icons.route_rounded,
              size: 105,
              color: Colors.white.withValues(alpha: 0.12),
            ),
          ),
          Positioned(
            right: 30,
            bottom: -26,
            child: Icon(
              Icons.directions_bus_rounded,
              size: 85,
              color: Colors.white.withValues(alpha: 0.12),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.17),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.20),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.waving_hand_rounded,
                      color: Color(0xFFFFE5A0),
                      size: 14,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Selamat datang',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'Halo, $_displayName!',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  height: 1.2,
                  letterSpacing: -0.7,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Mau pergi ke mana hari ini?',
                style: TextStyle(
                  color: Color(0xFFDBEAFE),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 15),
              const Row(
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFFDAF7E8),
                    size: 16,
                  ),
                  SizedBox(width: 7),
                  Text(
                    'Temukan perjalananmu dengan mudah',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchCard(int fare) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17365D).withValues(alpha: 0.055),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _softPurple,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.search_rounded,
                  color: _purple,
                  size: 24,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cari perjalanan',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Atur rute dan waktu keberangkatan',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _buildCityDropdown(
            label: 'BERANGKAT DARI',
            value: _origin,
            icon: Icons.trip_origin_rounded,
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _origin = value;

                if (_origin == _destination) {
                  _destination = _cities.firstWhere((city) => city != _origin);
                }

                _expandedTime = null;
              });
            },
          ),
          Padding(
            padding: const EdgeInsets.only(left: 21),
            child: SizedBox(
              height: 29,
              child: Row(
                children: [
                  Container(
                    width: 2,
                    height: 29,
                    decoration: BoxDecoration(
                      color: const Color(0xFFBFDBFE),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _buildCityDropdown(
            label: 'TUJUAN PERJALANAN',
            value: _destination,
            icon: Icons.location_on_rounded,
            onChanged: (value) {
              if (value == null) return;

              setState(() {
                _destination = value;

                if (_origin == _destination) {
                  _origin = _cities.firstWhere((city) => city != _destination);
                }

                _expandedTime = null;
              });
            },
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _swapCities,
              icon: const Icon(Icons.swap_vert_rounded, size: 19),
              label: const Text('Tukar rute'),
              style: TextButton.styleFrom(
                foregroundColor: _purple,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          const SizedBox(height: 9),
          const Divider(color: _border, height: 1),
          const SizedBox(height: 17),
          Row(
            children: [
              Expanded(
                child: _buildInfoTile(
                  label: 'TANGGAL',
                  icon: Icons.calendar_month_rounded,
                  value: '${_selectedDate.day} '
                      '${_shortMonth(_selectedDate.month)} '
                      '${_selectedDate.year}',
                  onTap: _selectDate,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(child: _buildPassengerTile()),
            ],
          ),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: _softPurple,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDBEAFE)),
            ),
            child: Row(
              children: [
                Container(
                  width: 39,
                  height: 39,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.payments_outlined,
                    color: _purple,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Subtotal tiket',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 11,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '${_formatRupiah(fare)}/orang • belum termasuk layanan',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    _formatRupiah(fare * _passengers),
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: _purpleDark,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
          SizedBox(
            width: double.infinity,
            height: 51,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_purple, _blue],
                ),
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: _purple.withValues(alpha: 0.18),
                    blurRadius: 13,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: () {
                  _recordUserActivity('trip_search');

                  setState(() {
                    _selectedTab = 0;
                    _expandedTime = null;
                  });
                },
                icon: const Icon(Icons.search_rounded, size: 20),
                label: const Text(
                  'Cari Jadwal',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _shortMonth(int month) {
    const months = [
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

    return months[month - 1];
  }

  Widget _buildCityDropdown({
    required String label,
    required String value,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 4, 10, 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: _softPurple,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _purple, size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 9,
                    letterSpacing: 0.65,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: value,
                    isExpanded: true,
                    isDense: true,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _muted,
                    ),
                    borderRadius: BorderRadius.circular(15),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                    items: _cities.map((city) {
                      return DropdownMenuItem<String>(
                        value: city,
                        child: Text(city),
                      );
                    }).toList(),
                    onChanged: onChanged,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile({
    required String label,
    required IconData icon,
    required String value,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _softBlue,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFDBEAFE)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.calendar_month_rounded,
                    size: 15,
                    color: _blue,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Ubah tanggal',
                style: TextStyle(
                  color: _blue,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPassengerTile() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F7FC),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.people_alt_outlined,
                size: 15,
                color: Color(0xFF2878B8),
              ),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'PENUMPANG',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _smallCounterButton(
                icon: Icons.remove_rounded,
                onPressed: _passengers > 1
                    ? () => setState(() => _passengers--)
                    : null,
              ),
              Expanded(
                child: Text(
                  '$_passengers',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _smallCounterButton(
                icon: Icons.add_rounded,
                onPressed: _passengers < 10
                    ? () => setState(() => _passengers++)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Maks. 10 orang',
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _smallCounterButton({
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: 25,
      height: 25,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Icon(
            icon,
            size: 15,
            color: onPressed == null ? _border : _purple,
          ),
        ),
      ),
    );
  }

  // JADWAL KEBERANGKATAN

  Widget _buildScheduleHeading(int count) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_purple, _blue],
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.schedule_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
        const SizedBox(width: 11),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jadwal Keberangkatan',
                style: TextStyle(
                  color: _ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Pilih waktu yang sesuai untuk perjalananmu.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: _softPurple,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              color: _purple,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSchedules(List<TranexTrip> schedules, int fare) {
    if (schedules.isEmpty) return _buildNoScheduleCard();
    return Column(children: [
      for (final trip in schedules)
        Padding(padding: const EdgeInsets.only(bottom: 12), child: _buildScheduleCard(trip, fare)),
    ]);
  }

  Widget _buildScheduleCard(TranexTrip trip, int ticketPrice) {
    final time = trip.pickup(_origin)!;
    final expanded = _expandedTime == trip.id;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: expanded ? const Color(0xFFBFDBFE) : _border,
        ),
        boxShadow: [
          BoxShadow(
            color: _purple.withValues(alpha: 0.035),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 16, 14, 15),
            child: Row(
              children: [
                Container(
                  width: 53,
                  height: 53,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_softPurple, _softBlue],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.directions_bus_filled_rounded,
                    color: _purple,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$time WIB',
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '$_origin → $_destination',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatRupiah(ticketPrice),
                      style: const TextStyle(
                        color: _purpleDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'per orang',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _border),
          Material(
            color: expanded ? _softPurple : Colors.transparent,
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(20),
            ),
            child: InkWell(
              onTap: () {
                setState(() {
                  _expandedTime = expanded ? null : trip.id;
                });
              },
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      size: 16,
                      color: _purple,
                    ),
                    const SizedBox(width: 7),
                    const Expanded(
                      child: Text(
                        'Detail jadwal',
                        style: TextStyle(
                          color: _purpleDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      expanded ? 'Tutup' : 'Lihat detail',
                      style: const TextStyle(
                        color: _purple,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: _purple,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState:
                expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox(
              width: double.infinity,
              height: 0,
            ),
            secondChild: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 3, 16, 17),
              decoration: const BoxDecoration(
                color: _softPurple,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  _detailRow(Icons.directions_bus_rounded, 'Rute utama bus', trip.routeTitle),
                  const SizedBox(height: 12),
                  _detailRow(Icons.access_time_rounded, 'Berangkat dari terminal', '${trip.departureTime} WIB'),
                  const SizedBox(height: 12),
                  for (final city in trip.orderedStops) ...[
                    _detailRow(Icons.location_on_outlined,
                      city == _origin ? '$city (Naik)' : city == _destination ? '$city (Turun)' : city,
                      '${trip.stopTimes[city]} WIB'),
                    const SizedBox(height: 8),
                  ],
                  const Divider(color: _border),
                  _detailRow(
                    Icons.calendar_month_rounded,
                    'Tanggal',
                    _formatDate(_selectedDate),
                  ),
                  const SizedBox(height: 12),
                  _detailRow(
                    Icons.route_rounded,
                    'Rute',
                    '$_origin ke $_destination',
                  ),
                  const SizedBox(height: 12),
                  _detailRow(
                    Icons.people_alt_outlined,
                    'Penumpang',
                    '$_passengers orang',
                  ),
                  const SizedBox(height: 12),
                  _detailRow(
                    Icons.payments_outlined,
                    'Subtotal tiket',
                    _formatRupiah(ticketPrice * _passengers),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openMaps(directions: false),
                          icon: const Icon(Icons.map_outlined, size: 17),
                          label: const Text('Lihat Peta'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _purple,
                            side: const BorderSide(color: _purple),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openMaps(directions: true),
                          icon: const Icon(Icons.directions_outlined, size: 17),
                          label: const Text('Petunjuk Arah'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _purple,
                            side: const BorderSide(color: _purple),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        if (!_isFuturePickup(time)) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Jam naik sudah lewat. Pilih jadwal lain.')));
                          setState(() => _expandedTime = null);
                          return;
                        }
                        _recordUserActivity(
                          'booking_continue',
                          details: {
                            'origin': _origin,
                            'destination': _destination,
                            'travelDate': _selectedDate.toIso8601String(),
                            'departureTime': time,
                            'tripId': trip.id,
                            'ticketPrice': ticketPrice,
                            'passengers': _passengers,
                          },
                        );

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PassengerDetailsScreen(
                              origin: _origin,
                              destination: _destination,
                              travelDate: _selectedDate,
                              departureTime: time,
                              ticketPrice: ticketPrice,
                              passengerCount: _passengers,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.confirmation_num_rounded,
                        size: 19,
                      ),
                      label: const Text(
                        'Pilih Tiket',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _purple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: _purple),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: _ink,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoScheduleCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Container(
            width: 65,
            height: 65,
            decoration: const BoxDecoration(
              color: _softPurple,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_busy_rounded,
              color: _purple,
              size: 30,
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'Tidak ada jadwal tersedia',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Pilih tanggal lain atau hubungi admin jika jadwal halte belum tersedia.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 17),
          OutlinedButton.icon(
            onPressed: _selectDate,
            icon: const Icon(
              Icons.calendar_month_rounded,
              size: 17,
            ),
            label: const Text('Pilih tanggal'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _purple,
              side: const BorderSide(color: _purple),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteInformation() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFEFF6FF),
            Color(0xFFF8FAFC),
          ],
        ),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: _purple,
            size: 22,
          ),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Perjalanan nyaman bersama TranexGo',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Pilih rute, tentukan waktu keberangkatan, '
                  'dan periksa kembali detail perjalananmu.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    height: 1.7,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // NAVIGASI BAWAH

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: _border),
        ),
        boxShadow: [
          BoxShadow(
            color: _purple.withValues(alpha: 0.045),
            blurRadius: 18,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 9, 13, 8),
          child: Row(
            children: [
              _navItem(
                index: 0,
                icon: Icons.home_rounded,
                label: 'Beranda',
              ),
              _navItem(
                index: 1,
                icon: Icons.confirmation_number_rounded,
                label: 'Tiket Saya',
              ),
              _navItem(
                index: 2,
                icon: Icons.person_rounded,
                label: 'Akun',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final selected = _selectedTab == index;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Material(
          color: selected ? _softPurple : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            onTap: () => _selectTab(index),
            borderRadius: BorderRadius.circular(15),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color: selected ? _purple : _muted,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                      color: selected ? _purple : _muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
