import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const Color _purple = Color(0xFF17365D);
const Color _ink = Color(0xFF172B4D);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE2E8F0);
const Color _soft = Color(0xFFEFF6FF);
const Color _green = Color(0xFF15803D);
const Color _red = Color(0xFFD13F5B);
const Color _amber = Color(0xFFB45309);

String _date(dynamic value, {bool time = false}) {
  if (value is! Timestamp) return 'Belum tercatat';
  final d = value.toDate().toLocal();
  final date = '${d.day}/${d.month}/${d.year}';
  return time ? '$date • ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}' : date;
}

class _Customer {
  final String id;
  final Map<String, dynamic> data;
  _Customer(this.id, this.data);
  String pick(List<String> keys) {
    for (final key in keys) {
      final v = data[key];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return '';
  }
  String get name => pick(['name', 'fullName', 'displayName', 'nama']);
  String get email => pick(['email']);
  String get phone => pick(['phone', 'phoneNumber', 'noHp', 'telepon']);
  bool get complete => name.isNotEmpty && email.isNotEmpty && phone.isNotEmpty;
  bool? get verified => data['emailVerified'] is bool ? data['emailVerified'] as bool : null;
  String get status => pick(['accountStatus']).toLowerCase();
  bool get blocked => status == 'blocked';
  String get statusLabel => blocked ? 'Diblokir' : status == 'active' ? 'Aktif' : 'Belum tercatat';
  String get verificationLabel => verified == true ? 'Terverifikasi' : verified == false ? 'Belum terverifikasi' : 'Belum tercatat';
  String get search => '$name $email $phone $id'.toLowerCase();
}

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});
  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final _search = TextEditingController();
  final _db = FirebaseFirestore.instance;
  late final _stream = _db.collection('users').snapshots();
  String _query = '';
  String _filter = 'Semua';
  bool _saving = false;
  static const _filters = ['Semua', 'Aktif', 'Diblokir', 'Status belum tercatat', 'Terverifikasi', 'Belum terverifikasi', 'Verifikasi belum tercatat', 'Profil lengkap', 'Profil belum lengkap'];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(_Customer u) {
    if (!u.search.contains(_query)) return false;
    return switch (_filter) {
      'Aktif' => u.status == 'active',
      'Diblokir' => u.blocked,
      'Status belum tercatat' => u.status != 'active' && !u.blocked,
      'Terverifikasi' => u.verified == true,
      'Belum terverifikasi' => u.verified == false,
      'Verifikasi belum tercatat' => u.verified == null,
      'Profil lengkap' => u.complete,
      'Profil belum lengkap' => !u.complete,
      _ => true,
    };
  }

  Widget _panel(Widget child, {EdgeInsets padding = const EdgeInsets.all(18)}) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _border)),
    child: child,
  );

  Widget _stat(IconData icon, String title, int count) => _panel(Row(children: [
    Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: _soft, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: _purple)),
    const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: _muted, fontSize: 11)),
      const SizedBox(height: 4),
      Text('$count', style: const TextStyle(color: _ink, fontSize: 23, fontWeight: FontWeight.w900)),
    ])),
  ]));

  Widget _chip(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: color.withValues(alpha: .10), borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
  );

  Color _statusColor(_Customer u) => u.blocked ? _red : u.status == 'active' ? _green : _muted;
  Color _verifiedColor(_Customer u) => u.verified == true ? _green : u.verified == false ? _amber : _muted;
  String _value(String v) => v.isEmpty ? 'Belum diisi' : v;

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 135, child: Text(label, style: const TextStyle(color: _muted, fontSize: 12))),
      Expanded(child: SelectableText(value, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w600))),
    ]),
  );

  Future<void> _openDetail(_Customer u) async {
    final action = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      title: Row(children: [
        const CircleAvatar(backgroundColor: _soft, child: Icon(Icons.person_outline, color: _purple)),
        const SizedBox(width: 12),
        Expanded(child: Text(_value(u.name), style: const TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 18))),
      ]),
      content: SizedBox(width: 490, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        _detail('UID', u.id),
        _detail('Nama', _value(u.name)),
        _detail('Email', _value(u.email)),
        _detail('Telepon', _value(u.phone)),
        _detail('Terdaftar', _date(u.data['createdAt'])),
        _detail('Login terakhir', _date(u.data['lastLoginAt'], time: true)),
        _detail('Role', u.pick(['role'])),
        const Divider(color: _border),
        _detail('Verifikasi email', u.verificationLabel),
        _detail('Kelengkapan profil', u.complete ? 'Lengkap' : 'Belum lengkap'),
        _detail('Status akun', u.statusLabel),
        if (u.blocked) ...[
          _detail('Diblokir pada', _date(u.data['blockedAt'], time: true)),
          _detail('Alasan', _value(u.pick(['blockedReason']))),
        ],
        const SizedBox(height: 8),
        const Text('Status verifikasi dan login terakhir berasal dari data Firestore yang tercatat. Status blokir membatasi pemesanan baru hanya jika Rules pembatasan telah diterapkan.', style: TextStyle(color: _muted, fontSize: 11, height: 1.5)),
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        if (u.pick(['role']) == 'user')
          OutlinedButton.icon(onPressed: _saving ? null : () => Navigator.pop(ctx, !u.blocked), icon: Icon(u.blocked ? Icons.check_circle_outline : Icons.block), label: Text(u.blocked ? 'Aktifkan kembali' : 'Blokir akun'), style: OutlinedButton.styleFrom(foregroundColor: u.blocked ? _green : _red)),
      ],
    ));
    if (!mounted || action == null) return;
    await _changeStatus(u, action);
  }

  Future<void> _changeStatus(_Customer u, bool block) async {
    if (_saving) return;
    final form = GlobalKey<FormState>();
    String reason = '';
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(block ? 'Blokir akun?' : 'Aktifkan kembali akun?'),
      content: SizedBox(width: 420, child: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(block ? 'Batasi pemesanan baru untuk ${_value(u.name)}. Tiket lama tidak dihapus.' : 'Aktifkan kembali akses pemesanan ${_value(u.name)}.'),
        if (block) ...[
          const SizedBox(height: 16),
          TextFormField(maxLines: 3, maxLength: 300, decoration: const InputDecoration(labelText: 'Alasan pemblokiran', border: OutlineInputBorder()), onChanged: (v) => reason = v.trim(), validator: (v) => (v ?? '').trim().isEmpty ? 'Alasan wajib diisi' : null),
        ],
      ]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: block ? _red : _purple), onPressed: () { if (form.currentState?.validate() ?? false) Navigator.pop(ctx, true); }, child: Text(block ? 'Blokir' : 'Aktifkan')),
      ],
    ));
    if (!mounted || confirmed != true || _saving) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    try {
      final ref = _db.collection('users').doc(u.id);
      await _db.runTransaction<void>((transaction) async {
        final fresh = await transaction.get(ref);
        if (!fresh.exists || fresh.data()?['role'] != 'user') throw StateError('Akun pelanggan tidak tersedia.');
        final current = fresh.data()?['accountStatus'];
        if ((current == 'blocked') == block) throw StateError('Status akun sudah berubah. Buka ulang detail.');
        transaction.update(ref, <String, dynamic>{
          'accountStatus': block ? 'blocked' : 'active',
          'blockedAt': block ? FieldValue.serverTimestamp() : null,
          'blockedReason': block ? reason : null,
          'statusUpdatedAt': FieldValue.serverTimestamp(),
          'statusUpdatedBy': uid,
        });
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(block ? 'Status akun disimpan sebagai diblokir.' : 'Status akun disimpan sebagai aktif.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengubah status: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100), child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        final all = (snapshot.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[])
          .where((d) => d.data()['role'] != 'admin')
          .map((d) => _Customer(d.id, d.data())).toList()..sort((a,b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        final users = all.where(_matches).toList();
        return ListView(padding: const EdgeInsets.fromLTRB(24, 24, 24, 40), children: [
          const Text('Pengguna', style: TextStyle(color: _ink, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -.6)),
          const SizedBox(height: 4),
          const Text('Kelola profil, verifikasi, dan akses akun pelanggan TranexGo.', style: TextStyle(color: _muted, fontSize: 12)),
          const SizedBox(height: 18),
          if (snapshot.hasError) _panel(Text('Gagal memuat data pengguna: ${snapshot.error}'))
          else if (!snapshot.hasData) const Center(child: CircularProgressIndicator())
          else ...[
            LayoutBuilder(builder: (context, c) {
              final cols = c.maxWidth >= 900 ? 4 : c.maxWidth >= 470 ? 2 : 1;
              final width = (c.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(spacing: 12, runSpacing: 12, children: [
                SizedBox(width: width, child: _stat(Icons.people_outline, 'Total Pengguna', all.length)),
                SizedBox(width: width, child: _stat(Icons.verified_user_outlined, 'Terverifikasi', all.where((u) => u.verified == true).length)),
                SizedBox(width: width, child: _stat(Icons.shield_outlined, 'Belum Terverifikasi', all.where((u) => u.verified == false).length)),
                SizedBox(width: width, child: _stat(Icons.block, 'Akun Diblokir', all.where((u) => u.blocked).length)),
              ]);
            }),
            const SizedBox(height: 10),
            Text('Verifikasi belum tercatat: ${all.where((u) => u.verified == null).length} akun', style: const TextStyle(color: _muted, fontSize: 11)),
            const SizedBox(height: 18),
            Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
              SizedBox(width: 420, child: TextField(controller: _search, onChanged: (v) => setState(() => _query = v.trim().toLowerCase()), decoration: InputDecoration(hintText: 'Cari nama, email, atau telepon...', prefixIcon: const Icon(Icons.search_rounded, color: _muted), filled: true, fillColor: Colors.white, enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _border)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _purple))))),
              Container(width: 245, padding: const EdgeInsets.symmetric(horizontal: 14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: _border)), child: DropdownButtonHideUnderline(child: DropdownButton<String>(value: _filter, isExpanded: true, items: [for (final f in _filters) DropdownMenuItem(value: f, child: Text(f, style: const TextStyle(color: _ink, fontSize: 12)))], onChanged: (v) => setState(() => _filter = v ?? 'Semua')))),
            ]),
            const SizedBox(height: 16),
            _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [const Expanded(child: Text('Daftar Pengguna', style: TextStyle(color: _ink, fontWeight: FontWeight.w800))), Text('${users.length} pengguna', style: const TextStyle(color: _muted, fontSize: 12))]),
              const SizedBox(height: 12),
              if (users.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 48), child: Center(child: Text(all.isEmpty ? 'Belum ada profil pelanggan di Firestore.' : 'Tidak ada pengguna yang cocok dengan pencarian.', style: const TextStyle(color: _muted))))
              else LayoutBuilder(builder: (context, c) => SingleChildScrollView(scrollDirection: Axis.horizontal, child: ConstrainedBox(constraints: BoxConstraints(minWidth: c.maxWidth), child: DataTable(
                columnSpacing: 24,
                headingRowColor: WidgetStateProperty.all(_soft),
                headingTextStyle: const TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 12),
                dataTextStyle: const TextStyle(color: _ink, fontSize: 12),
                columns: const [DataColumn(label: Text('No')), DataColumn(label: Text('Nama / Email')), DataColumn(label: Text('Telepon')), DataColumn(label: Text('Terdaftar')), DataColumn(label: Text('Verifikasi')), DataColumn(label: Text('Profil')), DataColumn(label: Text('Status Akun')), DataColumn(label: Text('Aksi'))],
                rows: [for (var i = 0; i < users.length; i++) DataRow(cells: [
                  DataCell(Text('${i+1}')),
                  DataCell(Row(mainAxisSize: MainAxisSize.min, children: [const CircleAvatar(radius: 15, backgroundColor: _soft, child: Icon(Icons.person_outline, size: 17, color: _purple)), const SizedBox(width: 9), Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_value(users[i].name), style: const TextStyle(fontWeight: FontWeight.w700)), Text(_value(users[i].email), style: const TextStyle(color: _muted, fontSize: 11))])])),
                  DataCell(Text(_value(users[i].phone))),
                  DataCell(Text(_date(users[i].data['createdAt']))),
                  DataCell(_chip(users[i].verificationLabel, _verifiedColor(users[i]))),
                  DataCell(_chip(users[i].complete ? 'Lengkap' : 'Belum lengkap', users[i].complete ? _green : _amber)),
                  DataCell(_chip(users[i].statusLabel, _statusColor(users[i]))),
                  DataCell(IconButton(tooltip: 'Lihat detail', onPressed: _saving ? null : () => _openDetail(users[i]), icon: const Icon(Icons.visibility_outlined, color: _purple))),
                ])],
              )))),
            ])),
            const SizedBox(height: 10),
            Text('Menampilkan ${users.length} dari ${all.length} pengguna', style: const TextStyle(color: _muted, fontSize: 11)),
          ],
        ]);
      },
    )),
  );
}
