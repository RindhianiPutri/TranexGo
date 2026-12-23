import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'payment_service.dart';
import 'home_screen.dart';

class PaymentScreen extends StatefulWidget {
  final String bookingId, origin, destination, departureTime;
  final DateTime travelDate;
  final int passengerCount, totalAmount;
  final List<int> seatNumbers;
  final String contactName, contactPhone, contactEmail;
  const PaymentScreen({super.key, required this.bookingId, required this.origin,
    required this.destination, required this.travelDate, required this.departureTime,
    required this.passengerCount, required this.seatNumbers, required this.contactName,
    required this.contactPhone, required this.contactEmail, required this.totalAmount});
  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const navy = Color(0xFF17365D), blue = Color(0xFF2878B8), ink = Color(0xFF172B4D),
      muted = Color(0xFF64748B), border = Color(0xFFE2E8F0), background = Color(0xFFF8FAFC);
  bool busy = false;
  String message = '';
  String? paymentUrl;
  String rupiah(int n) => 'Rp${n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
  Future<void> run(bool create) async {
    if (busy) return;
    setState(() { busy = true; message = ''; });
    try {
      final result = await PaymentService.post('/bookings/${widget.bookingId}/${create ? 'checkout' : 'check'}',
        create ? {'seats': widget.seatNumbers, 'expectedTotal': widget.totalAmount} : {});
      if (!mounted) return;
      setState(() {
        paymentUrl = result['paymentUrl'] as String? ?? paymentUrl;
        message = result['paymentStatus'] == 'paid' && ['dikonfirmasi','selesai'].contains(result['status']) ? 'Pembayaran berhasil. E-Tiket diterbitkan otomatis.' : '${result['message'] ?? 'Silakan selesaikan pembayaran di Midtrans.'}';
      });
    } catch(e) {
      if (mounted) setState(() => message = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  Future<void> openPayment() async {
    final uri = Uri.tryParse(paymentUrl ?? '');
    if (uri == null || uri.scheme != 'https' || uri.host != 'app.sandbox.midtrans.com') return;
    try {
      if (!await launchUrl(uri, webOnlyWindowName: '_blank') && mounted) {
        setState(() => message = 'Tidak dapat membuka Midtrans. Periksa pengaturan browser.');
      }
    } catch(e) { if (mounted) setState(() => message = '$e'); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: background,
    appBar: AppBar(title: const Text('Pembayaran', style: TextStyle(color: ink, fontWeight: FontWeight.bold)), backgroundColor: Colors.white, foregroundColor: ink, elevation: 0),
    body: StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
      stream: FirebaseFirestore.instance.collection('bookings').doc(widget.bookingId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Gagal memuat pemesanan: ${snapshot.error}'));
        final d = snapshot.data?.data();
        if (d == null) return const Center(child: CircularProgressIndicator());
        final paid = d['paymentStatus'] == 'paid';
        final status = '${d['status']}';
        final terminal = ['dibatalkan','selesai','dikonfirmasi'].contains(status);
        final issued = paid && ['dikonfirmasi','selesai'].contains(status) && d['qrPayload'] is String && (d['qrPayload'] as String).isNotEmpty;
        final url = paymentUrl ?? d['paymentUrl'] as String?;
        return ListView(padding: const EdgeInsets.all(18), children: [
          Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: const LinearGradient(colors: [navy,blue]), borderRadius: BorderRadius.circular(20)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('TOTAL PEMBAYARAN', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8), Text(rupiah((d['totalAmount'] as num?)?.toInt() ?? widget.totalAmount), style: const TextStyle(color: Colors.white,fontSize: 29,fontWeight: FontWeight.bold)),
            const SizedBox(height: 16), Text('${widget.origin} → ${widget.destination}',style: const TextStyle(color: Colors.white,fontSize: 17,fontWeight: FontWeight.bold)),
            Text('${widget.travelDate.day}/${widget.travelDate.month}/${widget.travelDate.year} • ${widget.departureTime} WIB',style: const TextStyle(color: Colors.white)),
            Text('${widget.passengerCount} penumpang • Kursi ${widget.seatNumbers.join(', ')}',style: const TextStyle(color: Colors.white70)),
          ])),
          const SizedBox(height: 20),
          Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white,border: Border.all(color: border),borderRadius: BorderRadius.circular(16)),child: Column(crossAxisAlignment: CrossAxisAlignment.start,children:[
            const Text('Pembayaran Midtrans',style: TextStyle(color: ink,fontWeight: FontWeight.bold,fontSize: 18)),
            const SizedBox(height: 8), const Text('QRIS, Bank Transfer dan E-Wallet sesuai metode yang tersedia di Snap.',style: TextStyle(color: muted)),
            const SizedBox(height: 12), Text('Email pemesan: ${widget.contactEmail}'),
            Text('Kode: ${d['bookingCode']}'),
            Text('Plat bus: ${d['plateNumber'] ?? 'Ditentukan saat checkout'}'),
            Text('Status: ${status == 'menunggu_pemilihan_kursi' ? 'Siap checkout' : status == 'menunggu_pembayaran' ? 'Menunggu pembayaran' : status == 'menunggu_konfirmasi' ? 'Sedang diverifikasi sistem' : issued ? 'Selesai' : status}'),
            Text('Pembayaran: ${paid ? 'Terverifikasi (Sandbox)' : d['paymentStatus'] ?? 'Belum bayar'}'),
          ])),
          const SizedBox(height: 16),
          Container(padding: const EdgeInsets.all(15),decoration: BoxDecoration(color: const Color(0xFFFFF7E8),borderRadius: BorderRadius.circular(14)),child: const Text('Mode Sandbox: tidak ada uang sungguhan. E-Tiket diterbitkan otomatis setelah pembayaran terverifikasi.',style: TextStyle(color: Color(0xFF805719)))),
          const SizedBox(height: 16),
          if (!paid && !terminal) ...[
            if (d['midtransOrderId'] == null) ElevatedButton(onPressed: busy ? null : () => run(true),style: ElevatedButton.styleFrom(backgroundColor: navy,foregroundColor: Colors.white,minimumSize: const Size.fromHeight(52)),child: Text(busy ? 'Memproses...' : 'Siapkan pembayaran Midtrans')),
            if (url != null) ElevatedButton(onPressed: busy ? null : () {paymentUrl = url; openPayment();},child: const Text('Buka halaman pembayaran')),
          ],
          if (!terminal && d['midtransOrderId'] != null) OutlinedButton(onPressed: busy ? null : () => run(false),child: const Text('Cek Status Pembayaran')),
          if (paid && !issued) const Padding(padding: EdgeInsets.all(12), child: Text('Pembayaran terverifikasi. Sistem sedang menyelesaikan penerbitan tiket.')),
          if (message.isNotEmpty) Padding(padding: const EdgeInsets.all(12),child: Text(message)),
          if (issued) const Padding(padding: EdgeInsets.all(12),child: Text('Pembayaran terverifikasi. Buka tab Selesai di Tiket Saya untuk E-Tiket.')),
          TextButton(onPressed: busy ? null : () => Navigator.pushAndRemoveUntil(context,MaterialPageRoute(builder: (_) => const HomeScreen()),(r)=>false),child: const Text('Kembali ke Beranda')),
        ]);
      },
    ),
  );
}
