
class BookingModel {
  final String origin;
  final String destination;
  final DateTime travelDate;
  final String departureTime;
  final int ticketPrice;
  final List<int> seatNumbers;
  final String passengerName;
  final String passengerPhone;
  final String passengerEmail;

  BookingModel({
    required this.origin,
    required this.destination,
    required this.travelDate,
    required this.departureTime,
    required this.ticketPrice,
    required this.seatNumbers,
    required this.passengerName,
    required this.passengerPhone,
    required this.passengerEmail,
  });

  int get passengerCount => seatNumbers.length;

  int get totalPrice => ticketPrice * passengerCount;

  String get formattedSeats {
    final seats = [...seatNumbers]..sort();
    return seats.map((seat) => 'K$seat').join(', ');
  }
}
