import 'reservation.dart';

enum InvoicePaymentStatus { unpaid, paid }

class BillingInvoice {
  const BillingInvoice({
    required this.id,
    required this.guestName,
    required this.phone,
    required this.roomName,
    required this.checkIn,
    required this.checkOut,
    required this.guestCount,
    required this.paymentMethod,
    required this.paymentReference,
    required this.totalAmount,
    required this.paymentStatus,
    required this.reservationStatus,
  });

  final String id;
  final String guestName;
  final String phone;
  final String roomName;
  final DateTime checkIn;
  final DateTime checkOut;
  final int guestCount;
  final PaymentMethod paymentMethod;
  final String paymentReference;
  final double totalAmount;
  final InvoicePaymentStatus paymentStatus;
  final ReservationStatus reservationStatus;

  BillingInvoice copyWith({InvoicePaymentStatus? paymentStatus}) =>
      BillingInvoice(
        id: id,
        guestName: guestName,
        phone: phone,
        roomName: roomName,
        checkIn: checkIn,
        checkOut: checkOut,
        guestCount: guestCount,
        paymentMethod: paymentMethod,
        paymentReference: paymentReference,
        totalAmount: totalAmount,
        paymentStatus: paymentStatus ?? this.paymentStatus,
        reservationStatus: reservationStatus,
      );

  factory BillingInvoice.fromJson(Map<String, dynamic> json) =>
      BillingInvoice(
        id: json['id'].toString(),
        guestName: json['guestName'] as String,
        phone: json['phone'] as String,
        roomName: json['roomName'] as String,
        checkIn: DateTime.parse(json['checkIn'] as String),
        checkOut: DateTime.parse(json['checkOut'] as String),
        guestCount: (json['guestCount'] as num).toInt(),
        paymentMethod: paymentMethodFromApi(json['paymentMethod'] as String),
        paymentReference: json['paymentReference'] as String? ?? '',
        totalAmount: (json['totalAmount'] as num).toDouble(),
        paymentStatus: InvoicePaymentStatus.values.byName(
          json['paymentStatus'] as String,
        ),
        reservationStatus: ReservationStatus.values.byName(
          json['reservationStatus'] as String,
        ),
      );
}
