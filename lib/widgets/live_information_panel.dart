import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

const _navy = Color(0xFF16324F);
const _ink = Color(0xFF1E293B);
const _muted = Color(0xFF64748B);
const _border = Color(0xFFE2E6EC);
const _warning = Color(0xFF986C18);

String _value(dynamic value) => value == null || value.toString().isEmpty ? '—' : value.toString();
String _time(dynamic value) {
  if (value is! Timestamp) return '—';
  final d = value.toDate().toUtc().add(const Duration(hours: 7));
  String pad(int n) => n.toString().padLeft(2, '0');
  return '${pad(d.day)}/${pad(d.month)}/${d.year} ${pad(d.hour)}:${pad(d.minute)} WIB';
}
bool _fresh(Map<String, dynamic> d) {
  final expires = d['expiresAt'];
  return expires is Timestamp && expires.toDate().isAfter(DateTime.now());
}
String _source(dynamic s) {
  switch (s) {
    case 'tomtom': return 'TomTom Traffic';
    case 'bmkg_forecast': return 'Prakiraan BMKG';
    case 'bmkg_alert': return 'Peringatan dini BMKG';
    default: return 'BMKG';
  }
}

class LiveInformationPanel extends StatefulWidget {
  final bool admin;
  const LiveInformationPanel({super.key, this.admin = false});
  @override
  State<LiveInformationPanel> createState() => _LiveInformationPanelState();
}

class _LiveInformationPanelState extends State<LiveInformationPanel> {
  late final _weather = FirebaseFirestore.instance.collection('live_weather').snapshots();
  late final _traffic = FirebaseFirestore.instance.collection('live_traffic').snapshots();
  late final _announcements = FirebaseFirestore.instance.collection('announcements').where('isAutomatic', isEqualTo: true).snapshots();
  late final _status = FirebaseFirestore.instance.collection('api_status').snapshots();
  Timer? _timer;
  String _filter = 'all';
  bool _showAll = false;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) { if (mounted) setState(() {}); });
  }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  Widget _box(List<Widget> children) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _border), borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );
  Widget _heading(String label, String source) => Row(children: [
    Expanded(child: Text(label, style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w700))),
    Text(source, style: const TextStyle(color: _muted, fontSize: 11)),
  ]);
  Widget _small(String label, {Color color = _muted}) => Text(label, style: TextStyle(color: color, fontSize: 12, height: 1.45));
  Widget _loading() => const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator(minHeight: 2));

  Widget _locationData(Stream<QuerySnapshot<Map<String, dynamic>>> stream, {required bool weather}) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: stream, builder: (context, snap) {
      final title = weather ? 'Prakiraan cuaca' : 'Kondisi lalu lintas';
      final source = weather ? 'BMKG' : 'TomTom';
      final rows = <String, Map<String, dynamic>>{for (final d in snap.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[]) d.data()['location'].toString(): d.data()};
      return _box([
        _heading(title, source), const SizedBox(height: 10),
        if (snap.hasError) _small('Gagal membaca informasi. Periksa Firestore Rules.')
        else if (!snap.hasData) _loading()
        else for (final name in ['Padang', 'Pariaman', 'Tiku', 'Lubuk Basung']) ...[
          Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(weather ? Icons.cloud_outlined : Icons.directions_car_outlined, color: _navy, size: 21),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w600)),
              if (rows[name] == null) _small('Data belum tersedia')
              else if (!_fresh(rows[name]!)) _small('Data kedaluwarsa — menunggu pembaruan', color: _warning)
              else if (weather) ...[
                _small('${_value(rows[name]!['description'])} • ${_value(rows[name]!['temperature'])}°C'),
                _small('Prakiraan: ${_time(rows[name]!['forecastAt'])}'),
                _small('Diproduksi: ${_time(rows[name]!['producedAt'])}'),
              ] else ...[
                _small(_value(rows[name]!['condition'])),
                _small('${_value(rows[name]!['currentSpeed'])} km/jam • Keyakinan: ${rows[name]!['confidence'] is num ? ((rows[name]!['confidence'] as num) * 100).toStringAsFixed(0) : '—'}%'),
                _small('Diperiksa: ${_time(rows[name]!['updatedAt'])}'),
              ],
            ])),
          ])),
          if (name != 'Lubuk Basung') const Divider(height: 1, color: _border),
        ],
        const SizedBox(height: 8),
        _small(weather ? 'Prakiraan, bukan pengamatan cuaca langsung.' : 'Hanya segmen di sekitar titik pemantauan, bukan seluruh rute.'),
      ]);
    });
  }

  Widget _apiStatus() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: _status, builder: (context, snap) {
    final rows = <String, Map<String,dynamic>>{for (final d in snap.data?.docs ?? <QueryDocumentSnapshot<Map<String,dynamic>>>[]) d.id: d.data()};
    const names = {'tomtom_incidents':'TomTom insiden','tomtom_flow':'TomTom arus','bmkg_forecast':'BMKG prakiraan','bmkg_alert':'BMKG peringatan dini'};
    return _box([
      _heading('Status sumber data', 'Otomatis'), const SizedBox(height: 8),
      if (snap.hasError) _small('Gagal membaca status API')
      else if (!snap.hasData) _loading()
      else for (final entry in names.entries) ...[
        Builder(builder: (context) {
          final d = rows[entry.key]; final checked = d?['checkedAt'];
          final stale = checked is! Timestamp || DateTime.now().difference(checked.toDate()) > Duration(minutes: entry.key == 'bmkg_forecast' ? 65 : 25);
          final ok = d?['ok'] == true && !stale;
          return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Expanded(child: Text(entry.value, style: const TextStyle(fontSize: 13, color: _ink))), Text(ok ? 'Berhasil' : d == null ? 'Belum tersedia' : stale ? 'Belum diperbarui' : 'Gagal', style: TextStyle(fontSize: 12, color: ok ? const Color(0xFF23845B) : _warning))]),
            if (widget.admin && d != null) _small(_value(d['detail'])),
            _small('Pemeriksaan: ${_time(checked)}'),
          ]));
        }),
      ],
    ]);
  });

  Widget _notices() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: _announcements, builder: (context, snap) {
    final rows = (snap.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[]).map((d) => d.data()).where((d) => d['isActive'] == true && _fresh(d) && (_filter == 'all' || d['source'] == _filter)).toList();
    rows.sort((a,b) {
      final severity = (b['severity'] == 'warning' ? 1 : 0).compareTo(a['severity'] == 'warning' ? 1 : 0);
      if (severity != 0) return severity;
      final x = a['updatedAt'], y = b['updatedAt']; return x is Timestamp && y is Timestamp ? y.compareTo(x) : 0;
    });
    return _box([
      _heading('Pengumuman otomatis', 'TomTom / BMKG'), const SizedBox(height: 10),
      if (widget.admin) ...[
        Wrap(spacing: 6, runSpacing: 4, children: [for (final e in const {'all':'Semua','tomtom':'Jalan','bmkg_forecast':'Prakiraan','bmkg_alert':'Peringatan dini'}.entries)
          ChoiceChip(label: Text(e.value), selected: _filter == e.key, onSelected: (_) => setState(() => _filter = e.key))]),
        const SizedBox(height: 10),
      ],
      if (snap.hasError) _small('Gagal memuat pengumuman.')
      else if (!snap.hasData) _loading()
      else if (rows.isEmpty) _small('Tidak ada pengumuman aktif yang tersedia. Ini bukan jaminan jalan aman atau cuaca baik.')
      else for (final d in rows.take(widget.admin || _showAll ? rows.length : 3)) ...[
        const Divider(color: _border),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(d['severity'] == 'warning' ? Icons.warning_amber_rounded : Icons.info_outline, color: d['severity'] == 'warning' ? _warning : _navy, size: 22),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_value(d['title']), style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 5), _small(_value(d['message'])),
            const SizedBox(height: 6), _small('Sumber: ${_source(d['source'])}'),
            if (d['forecastAt'] != null) _small('Prakiraan: ${_time(d['forecastAt'])}'),
            if (d['startAt'] != null) _small('Mulai: ${_time(d['startAt'])}'),
            if (d['endAt'] != null) _small('Berakhir: ${_time(d['endAt'])}'),
            _small('Diperiksa: ${_time(d['updatedAt'])}'),
          ])),
        ]), const SizedBox(height: 8),
      ],
      if (!widget.admin && rows.length > 3) TextButton(onPressed: () => setState(() => _showAll = !_showAll), child: Text(_showAll ? 'Tampilkan lebih sedikit' : 'Lihat semua (${rows.length})')),
    ]);
  });
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    if (!widget.admin) ...[const Text('Kondisi Perjalanan', style: TextStyle(color: _ink, fontSize: 17, fontWeight: FontWeight.w700)), const SizedBox(height: 8)],
    _notices(), const SizedBox(height: 12),
    _locationData(_weather, weather: true), const SizedBox(height: 12),
    _locationData(_traffic, weather: false), const SizedBox(height: 12),
    _apiStatus(), const SizedBox(height: 6),
    _small('Informasi berkala, bukan pemantauan GPS bus. Sumber: BMKG dan TomTom.'),
  ]);
}
