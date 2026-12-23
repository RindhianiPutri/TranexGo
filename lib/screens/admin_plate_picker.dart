import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class PlateRow extends StatelessWidget {
  final String bookingId;
  const PlateRow({super.key, required this.bookingId});
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('bookings').doc(bookingId).snapshots(),
      builder: (context, snapshot) {
        final plate = (snapshot.data?.data()?['plateNumber'] ?? '').toString();
        return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
          const SizedBox(width: 110, child: Text('Plat bus', style: TextStyle(color: Color(0xFF64748B), fontSize: 12))),
          Expanded(child: Text(snapshot.hasError ? 'Gagal memuat' : plate.isEmpty ? 'Belum ditetapkan' : plate,
            style: const TextStyle(color: Color(0xFF172B4D), fontSize: 12, fontWeight: FontWeight.w700))),
        ]));
      },
    );
  }
}
