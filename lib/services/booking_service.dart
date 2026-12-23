import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BookingService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String> createBooking({
    required String origin,
    required String destination,
    required String travelDate,
    required String departureTime,
    required int passengerCount,
    required int ticketPrice,
    required List<Map<String, dynamic>> passengers,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Silakan login terlebih dahulu sebelum memesan tiket.',
      );
    }

    if (passengerCount < 1 ||
        passengers.length != passengerCount) {
      throw Exception(
        'Jumlah data penumpang tidak sesuai.',
      );
    }

    if (origin == destination) {
      throw Exception(
        'Kota asal dan tujuan tidak boleh sama.',
      );
    }

    if (ticketPrice < 0) {
      throw Exception('Tarif tiket tidak valid.');
    }

    // Membuat referensi dokumen baru.
    final document =
        _firestore.collection('bookings').doc();

    final bookingCode =
        'TRX-${document.id.substring(0, 8).toUpperCase()}';

    final totalFare = ticketPrice * passengerCount;

    await document.set({
      'userId': user.uid,
      'userEmail': user.email,
      'bookingCode': bookingCode,
      'origin': origin,
      'destination': destination,
      'travelDate': travelDate,
      'departureTime': departureTime,
      'passengerCount': passengerCount,
      'ticketPrice': ticketPrice,
      'totalFare': totalFare,
      'passengers': passengers,
      'status': 'menunggu_konfirmasi',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return bookingCode;
  }
}