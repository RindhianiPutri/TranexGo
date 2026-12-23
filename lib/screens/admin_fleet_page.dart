import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

const Color _purple = Color(0xFF16324F);
const Color _ink = Color(0xFF1E293B);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE2E6EC);
const Color _softPurple = Color(0xFFF0F4F8);
const Color _green = Color(0xFF1E9E5A);
const Color _red = Color(0xFFD13F5B);

const int _targetFleet = 8;
const int _seatCapacity = 18;
const List<String> _routes = [
  'Padang - Lubuk Basung',
  'Lubuk Basung - Padang',
];

String _mainRoute(dynamic value) {
  final route = (value ?? '').toString().trim();
  if (_routes.contains(route)) return route;
  final cities = ['padang', 'pariaman', 'tiku', 'lubuk basung'];
  final parts = route.split(RegExp(r'\s*(?:-|→|–|—)\s*'));
  if (parts.length == 2) {
    String city(String x) {
      final v = x.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
      return v == 'lb' ? 'lubuk basung' : v;
    }
    final from = cities.indexOf(city(parts.first));
    final to = cities.indexOf(city(parts.last));
    if (from >= 0 && to >= 0 && from != to) {
      return from < to ? _routes.first : _routes.last;
    }
  }
  return '';
}

String _plateKey(dynamic value) =>
    (value ?? '').toString().toUpperCase().replaceAll(RegExp(r'\s+'), '');

String _normalizedStatus(dynamic value) {
  final v = (value ?? '').toString().trim().toLowerCase();
  if (['aktif', 'active'].contains(v)) return 'aktif';
  if (['nonaktif', 'non aktif', 'non-aktif', 'inactive'].contains(v)) return 'nonaktif';
  return '';
}

bool? _demoFlag(Map<String, dynamic> d) {
  if (_plateKey(d['plateNumber']).startsWith('DEMO-')) return true;
  final v = d['isDemo'];
  if (v == null) return false;
  if (v is bool) return v;
  if ('$v'.trim().toLowerCase() == 'true') return true;
  if ('$v'.trim().toLowerCase() == 'false') return false;
  return null;
}

bool _validPlate(dynamic v, bool demo) {
  final key = _plateKey(v);
  return RegExp(r'^[A-Z]{1,2}[0-9]{1,4}[A-Z]{0,3}$').hasMatch(key) ||
      (demo && RegExp(r'^DEMO-[0-9]+$').hasMatch(key));
}

bool _eligible(Map<String, dynamic> d) =>
    d['status'] == 'aktif' && d['capacity'] == 18 && d['capacity'] is int &&
    d['isDemo'] is bool && _validPlate(d['plateNumber'], d['isDemo'] == true) &&
    _routes.contains(d['route']);

class AdminFleetPage extends StatelessWidget {
  const AdminFleetPage({super.key});

  Future<void> _openForm(
    BuildContext context, {
    String? id,
    Map<String, dynamic>? data,
  }) async {
    final messenger = ScaffoldMessenger.of(context);

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _BusFormDialog(initial: data),
    );

    if (result == null) return;

    try {
      final col = FirebaseFirestore.instance.collection('fleet');

      final existing = await col.get();
      if (existing.docs.any((doc) => doc.id != id &&
          _plateKey(doc.data()['plateNumber']) == _plateKey(result['plateNumber']))) {
        messenger.showSnackBar(const SnackBar(content: Text('Nomor polisi sudah terdaftar.')));
        return;
      }
      if (id == null && existing.docs.length >= _targetFleet) {
        messenger.showSnackBar(const SnackBar(content: Text('Armada sudah mencapai 8 unit.')));
        return;
      }
      if (id == null) {
        await col.add({
          ...result,
          'createdAt': FieldValue.serverTimestamp(),
        });
        messenger.showSnackBar(
          const SnackBar(content: Text('Bus berhasil ditambahkan.')),
        );
      } else {
        await col.doc(id).update({...result, 'updatedAt': FieldValue.serverTimestamp()});
        messenger.showSnackBar(
          const SnackBar(content: Text('Data bus berhasil diperbarui.')),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    }
  }

  Future<void> _completeFleet(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final db = FirebaseFirestore.instance;
    final col = db.collection('fleet');
    try {
      final before = await col.get(const GetOptions(source: Source.server));
      if (!context.mounted) return;
      final missing = _targetFleet - before.docs.length;
      if (missing < 0) {
        messenger.showSnackBar(const SnackBar(content: Text('Armada melebihi 8 unit. Periksa data terlebih dahulu.')));
        return;
      }
      final rows = await showDialog<List<Map<String, dynamic>>>(
        context: context,
        builder: (_) => _CompleteFleetDialog(
          missing: missing,
          existingPlates: before.docs.map((d) => _plateKey(d.data()['plateNumber'])).toSet(),
          forwardCount: before.docs.where((d) => _mainRoute(d.data()['route']) == _routes.first).length,
        ),
      );
      if (rows == null) return;
      final fresh = await col.get(const GetOptions(source: Source.server));
      if (fresh.docs.length + rows.length != _targetFleet) {
        throw StateError('Jumlah armada berubah. Buka kembali Lengkapi 8 Armada.');
      }
      final keys = fresh.docs.map((d) => _plateKey(d.data()['plateNumber'])).toSet();
      final batch = db.batch();
      for (final doc in fresh.docs) {
        final route = _mainRoute(doc.data()['route']);
        batch.update(doc.reference, {
          'capacity': _seatCapacity,
          if (route.isNotEmpty) 'route': route,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      for (final row in rows) {
        if (!keys.add(_plateKey(row['plateNumber']))) {
          throw StateError('Nomor polisi duplikat. Ulangi pengisian.');
        }
        batch.set(col.doc(), {
          ...row,
          'capacity': _seatCapacity,
          'company': 'TranexGo',
          'region': 'Sumatera Barat',
          'base': 'Lubuk Basung',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      if (context.mounted) {
        messenger.showSnackBar(const SnackBar(content: Text('Armada lengkap: 8 unit, masing-masing 18 kursi.')));
      }
    } catch (e) {
      if (context.mounted) messenger.showSnackBar(SnackBar(content: Text('Gagal melengkapi armada: $e')));
    }
  }

  Future<void> _standardize(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final db = FirebaseFirestore.instance;
    try {
      final snapshot = await db.collection('fleet').get(const GetOptions(source: Source.server));
      final updates = <String, Map<String, dynamic>>{};
      final notes = <String>[];
      final seen = <String>{};
      for (final doc in snapshot.docs) {
        final d = doc.data();
        final route = _mainRoute(d['route']);
        final status = _normalizedStatus(d['status']);
        final demo = _demoFlag(d);
        final plate = _plateKey(d['plateNumber']);
        if (plate.isEmpty || !seen.add(plate)) notes.add('${doc.id}: plat kosong atau duplikat');
        if (demo == null || !_validPlate(d['plateNumber'], demo == true)) notes.add('${doc.id}: periksa plat / isDemo');
        if (route.isEmpty) notes.add('${doc.id}: rute tidak dikenali');
        if (status.isEmpty) notes.add('${doc.id}: status tidak dikenali; tidak diaktifkan otomatis');
        final patch = <String, dynamic>{
          if (d['capacity'] != 18 || d['capacity'] is! int) 'capacity': 18,
          if (route.isNotEmpty && route != d['route']) 'route': route,
          if (status.isNotEmpty && status != d['status']) 'status': status,
          if (demo != null && d['isDemo'] != demo) 'isDemo': demo,
          if (d['company'] == null) 'company': 'TranexGo',
          if (d['region'] == null) 'region': 'Sumatera Barat',
          if (d['base'] == null) 'base': 'Lubuk Basung',
        };
        if (patch.isNotEmpty) updates[doc.id] = patch;
      }
      if (!context.mounted) return;
      final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Sinkronisasi Armada'),
        content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
          children: [
            Text('${updates.length} dokumen akan diperbarui. Kapasitas distandarkan menjadi 18. ID, plat, field tambahan dan riwayat tidak dihapus. Bus nonaktif tidak diaktifkan otomatis.'),
            const SizedBox(height: 12),
            if (notes.isEmpty) const Text('Tidak ada masalah format yang terdeteksi.') else ...[
              const Text('Perlu diperiksa manual:'),
              for (final note in notes) Text('• $note'),
            ],
          ],
        ))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Terapkan')),
        ],
      ));
      if (ok != true) return;
      if (updates.isNotEmpty) {
        await db.runTransaction((tx) async {
          // Tolak bila data berubah setelah pratinjau.
          for (final doc in snapshot.docs) {
            final fresh = await tx.get(doc.reference);
            final before = doc.data();
            final after = fresh.data();
            if (after == null || ['capacity','route','status','isDemo','plateNumber','company','region','base','updatedAt'].any((k) => before[k] != after[k])) {
              throw StateError('Data berubah. Jalankan sinkronisasi ulang.');
            }
          }
          for (final doc in snapshot.docs) {
            final patch = updates[doc.id];
            if (patch != null) tx.update(doc.reference, {...patch, 'updatedAt': FieldValue.serverTimestamp()});
          }
        });
      }
      if (context.mounted) messenger.showSnackBar(SnackBar(content: Text('${updates.length} armada disinkronkan. ${notes.length} catatan perlu diperiksa.')));
    } catch (e) {
      if (context.mounted) messenger.showSnackBar(SnackBar(content: Text('Gagal sinkronisasi: $e')));
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    String id,
    String plate,
  ) async {
    final messenger = ScaffoldMessenger.of(context);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Nonaktifkan bus?'),
        content: Text('Bus "$plate" dinonaktifkan. ID dan riwayat tetap tersimpan. Jangan nonaktifkan bus yang masih memiliki perjalanan terjadwal.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: _red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await FirebaseFirestore.instance.collection('fleet').doc(id).update({'status': 'nonaktif', 'updatedAt': FieldValue.serverTimestamp()});
      messenger.showSnackBar(const SnackBar(content: Text('Bus dinonaktifkan.')));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal menghapus: $e')),
      );
    }
  }

  Widget _summaryCard(IconData icon, String title, int count) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _softPurple,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _purple, size: 22),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$count unit',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('fleet').snapshots(),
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

            final docs = [...(snapshot.data?.docs ?? [])]..sort((a, b) {
                final ta = a.data()['createdAt'];
                final tb = b.data()['createdAt'];
                if (ta is Timestamp && tb is Timestamp) {
                  return ta.compareTo(tb);
                }
                return 0;
              });

            final activeCount = docs
                .where((d) => d.data()['status'] == 'aktif')
                .length;

            return ListView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  runSpacing: 12,
                  spacing: 12,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Armada',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Data bus TranexGo (Sumatera Barat, Lubuk Basung).',
                          style: TextStyle(color: _muted, fontSize: 12),
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _purple,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                      ),
                      onPressed: docs.length >= _targetFleet ? null : () => _openForm(context),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Tambah Armada'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    _summaryCard(
                        Icons.directions_bus_rounded, 'Total Bus', docs.length),
                    _summaryCard(Icons.check_circle_outline_rounded, 'Aktif',
                        activeCount),
                  ],
                ),
                const SizedBox(height: 12),
                for (final route in _routes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('$route: ${docs.where((d) => _eligible(d.data()) && d.data()['route'] == route).length}/4 bus siap (sebelum cek duplikat)', style: const TextStyle(color: _muted, fontSize: 13)),
                  ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: _purple),
                      onPressed: docs.length > _targetFleet ? null : () => _completeFleet(context),
                      icon: const Icon(Icons.playlist_add_check_rounded, size: 18),
                      label: const Text('Lengkapi 8 Armada'),
                    ),
                    OutlinedButton.icon(
                      onPressed: docs.isEmpty ? null : () => _standardize(context),
                      icon: const Icon(Icons.settings_outlined, size: 18),
                      label: const Text('Sinkronisasi Armada'),
                    ),
                    Text(
                      docs.length < _targetFleet
                          ? 'Tambahkan ${_targetFleet - docs.length} bus untuk mencapai 8 unit.'
                          : docs.length == _targetFleet
                              ? 'Target 8 armada tercapai.'
                              : 'Jumlah armada melebihi target 8 unit. Periksa data.',
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: docs.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 56),
                          child: Center(
                            child: Text(
                              'Belum ada bus. Klik "Tambah Armada".',
                              style: TextStyle(color: _muted),
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            columnSpacing: 36,
                            headingTextStyle: const TextStyle(
                              color: _ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                            dataTextStyle:
                                const TextStyle(color: _ink, fontSize: 12),
                            columns: const [
                              DataColumn(label: Text('No')),
                              DataColumn(label: Text('Nomor Polisi')),
                              DataColumn(label: Text('Rute')),
                              DataColumn(label: Text('Kapasitas')),
                              DataColumn(label: Text('Status')),
                              DataColumn(label: Text('Aksi')),
                            ],
                            rows: [
                              for (var i = 0; i < docs.length; i++)
                                _row(context, i, docs[i]),
                            ],
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  DataRow _row(
    BuildContext context,
    int index,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();
    final plate = (d['plateNumber'] ?? '-').toString();
    final route = (d['route'] ?? '-').toString();
    final active = d['status'] == 'aktif';
    final color = active ? _green : _muted;

    return DataRow(
      cells: [
        DataCell(Text('${index + 1}')),
        DataCell(
          Text(plate, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        DataCell(Text(route)),
        DataCell(Text("${d['capacity'] ?? '-'} Kursi")),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              d['isDemo'] == true ? (active ? 'Simulasi aktif' : 'Simulasi nonaktif') : (active ? 'Aktif' : 'Nonaktif'),
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Ubah',
                icon: const Icon(Icons.edit_outlined, color: _purple, size: 19),
                onPressed: () => _openForm(context, id: doc.id, data: d),
              ),
              IconButton(
                tooltip: 'Nonaktifkan',
                icon: const Icon(Icons.delete_outline_rounded,
                    color: _red, size: 19),
                onPressed: () => _confirmDelete(context, doc.id, plate),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BusFormDialog extends StatefulWidget {
  final Map<String, dynamic>? initial;

  const _BusFormDialog({this.initial});

  @override
  State<_BusFormDialog> createState() => _BusFormDialogState();
}

class _BusFormDialogState extends State<_BusFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _plate;
  late String _status;
  late String _route;
  late bool _demo;

  @override
  void initState() {
    super.initState();
    final d = widget.initial;
    _plate = TextEditingController(text: (d?['plateNumber'] ?? '').toString());
    _status = d == null ? 'aktif' : (_normalizedStatus(d['status']) == 'aktif' ? 'aktif' : 'nonaktif');
    _demo = d != null && _demoFlag(d) == true;
    final r = _mainRoute(d?['route']);
    _route = _routes.contains(r) ? r : _routes.first;
  }

  @override
  void dispose() {
    _plate.dispose();
    super.dispose();
  }

  InputDecoration _dec(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF7F8FA),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _purple, width: 1.4),
      ),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(context).pop({
      'plateNumber': _plate.text.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' '),
      'capacity': _seatCapacity,
      'isDemo': _demo,
      'status': _status,
      'route': _route,
      'company': 'TranexGo',
      'region': 'Sumatera Barat',
      'base': 'Lubuk Basung',
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;

    return AlertDialog(
      backgroundColor: Colors.white,
      title: Text(
        isEdit ? 'Ubah Armada' : 'Tambah Armada',
        style: const TextStyle(
          color: _ink,
          fontSize: 17,
          fontWeight: FontWeight.w900,
        ),
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _plate,
                  textCapitalization: TextCapitalization.characters,
                  decoration: _dec('Nomor polisi', hint: 'Contoh: BA 7021 LU'),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return 'Nomor polisi wajib diisi.';
                    if (!_validPlate(t, _demo) || (!_demo && _plateKey(t).startsWith('DEMO-'))) {
                      return 'Format tidak valid. Contoh: BA 7021 LU';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _route,
                  isExpanded: true,
                  decoration: _dec('Rute'),
                  items: _routes
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) => setState(() => _route = v ?? _routes.first),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Armada simulasi (Sandbox)'),
                  subtitle: const Text('Boleh aktif untuk pengujian, bukan armada operasional.'),
                  value: _demo,
                  onChanged: (v) => setState(() => _demo = v ?? false),
                ),
                const SizedBox(height: 14),
                InputDecorator(
                  decoration: _dec('Kapasitas (kursi)'),
                  child: const Text('18 Kursi', style: TextStyle(color: _ink)),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: _dec('Status'),
                  items: const [
                    DropdownMenuItem(value: 'aktif', child: Text('Aktif')),
                    DropdownMenuItem(
                        value: 'nonaktif', child: Text('Nonaktif')),
                  ],
                  onChanged: (v) => setState(() => _status = v ?? 'aktif'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: _purple),
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}


class _CompleteFleetDialog extends StatefulWidget {
  final int missing;
  final int forwardCount;
  final Set<String> existingPlates;
  const _CompleteFleetDialog({required this.missing, required this.forwardCount, required this.existingPlates});
  @override
  State<_CompleteFleetDialog> createState() => _CompleteFleetDialogState();
}

class _CompleteFleetDialogState extends State<_CompleteFleetDialog> {
  final _form = GlobalKey<FormState>();
  late final List<TextEditingController> _plates;
  late final List<String> _directions;
  bool _demo = false;

  @override
  void initState() {
    super.initState();
    _plates = List.generate(widget.missing, (_) => TextEditingController());
    _directions = List.generate(widget.missing, (i) => widget.forwardCount + i < 4 ? _routes.first : _routes.last);
  }

  @override
  void dispose() {
    for (final controller in _plates) { controller.dispose(); }
    super.dispose();
  }

  void _save() {
    if (!_demo && !_form.currentState!.validate()) return;
    final keys = {...widget.existingPlates};
    final rows = <Map<String, dynamic>>[];
    var demoIndex = 1;
    for (var i = 0; i < widget.missing; i++) {
      var plate = _plates[i].text.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
      if (_demo) {
        do {
          plate = 'DEMO-${(demoIndex++).toString().padLeft(2, '0')}';
        } while (keys.contains(_plateKey(plate)));
      }
      if (!keys.add(_plateKey(plate))) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nomor polisi tidak boleh sama.')));
        return;
      }
      rows.add({
        'plateNumber': plate,
        'route': _directions[i],
        'status': 'aktif',
        'isDemo': _demo,
      });
    }
    Navigator.of(context).pop(rows);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      title: const Text('Lengkapi 8 Armada', style: TextStyle(color: _ink, fontWeight: FontWeight.w800)),
      content: SizedBox(width: 440, child: SingleChildScrollView(child: Form(
        key: _form,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Tambah ${widget.missing} bus dan standarkan seluruh kapasitas menjadi 18 kursi. Data lama tidak dihapus.', style: const TextStyle(color: _muted)),
          if (widget.missing > 0) ...[
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Gunakan data simulasi aktif (Sandbox)'),
              subtitle: const Text('Nomor DEMO digunakan untuk pengujian Sandbox saja.'),
              value: _demo,
              onChanged: (v) => setState(() => _demo = v ?? false),
            ),
            for (var i = 0; i < widget.missing; i++) ...[
              if (!_demo) TextFormField(
                controller: _plates[i],
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(labelText: 'Nomor polisi bus tambahan ${i + 1}', hintText: 'BA 1234 XX'),
                validator: (v) => RegExp(r'^[A-Za-z]{1,2}\s?\d{1,4}\s?[A-Za-z]{1,3}$').hasMatch((v ?? '').trim()) ? null : 'Masukkan nomor polisi yang valid.',
              ) else Text('Bus simulasi ${i + 1}'),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _directions[i],
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Rute utama'),
                items: _routes.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                onChanged: (v) { if (v != null) setState(() => _directions[i] = v); },
              ),
              const SizedBox(height: 14),
            ],
          ],
        ]),
      ))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: _purple), onPressed: _save, child: const Text('Simpan 8 Armada')),
      ],
    );
  }
}
