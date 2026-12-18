enum ReservationStatus { pending, confirmed, checkedIn, checkedOut, cancelled }

enum PaymentMethod { gcash, cash, payMaya }

extension PaymentMethodLabel on PaymentMethod {
  String get label => switch (this) {
    PaymentMethod.gcash => 'GCash',
    PaymentMethod.cash => 'Cash',
    PaymentMethod.payMaya => 'PayMaya',
  };

  String get apiValue => switch (this) {
    PaymentMethod.gcash => 'gcash',
    PaymentMethod.cash => 'cash',
    PaymentMethod.payMaya => 'paymaya',
  };

}

PaymentMethod paymentMethodFromApi(String value) => switch (value) {
  'gcash' => PaymentMethod.gcash,
  'paymaya' => PaymentMethod.payMaya,
  _ => PaymentMethod.cash,
};

extension ReservationStatusLabel on ReservationStatus {
  String get label => switch (this) {
    ReservationStatus.pending => 'Pending',
    ReservationStatus.confirmed => 'Confirmed',
    ReservationStatus.checkedIn => 'Checked in',
    ReservationStatus.checkedOut => 'Checked out',
    ReservationStatus.cancelled => 'Cancelled',
  };
}

class ResortReservation {
  const ResortReservation({
    required this.id,
    required this.guestName,
    required this.phone,
    required this.roomId,
    required this.checkIn,
    required this.checkOut,
    required this.guestCount,
    required this.status,
    this.notes = '',
    this.paymentMethod = PaymentMethod.cash,
    this.paymentReference = '',
  });

  final String id;
  final String guestName;
  final String phone;
  final String roomId;
  final DateTime checkIn;
  final DateTime checkOut;
  final int guestCount;
  final ReservationStatus status;
  final String notes;
  final PaymentMethod paymentMethod;
  final String paymentReference;

  int get nights => checkOut.difference(checkIn).inDays;

  ResortReservation copyWith({ReservationStatus? status}) => ResortReservation(
    id: id,
    guestName: guestName,
    phone: phone,
    roomId: roomId,
    checkIn: checkIn,
    checkOut: checkOut,
    guestCount: guestCount,
    status: status ?? this.status,
    notes: notes,
    paymentMethod: paymentMethod,
    paymentReference: paymentReference,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'guestName': guestName,
    'phone': phone,
    'roomId': roomId,
    'checkIn': checkIn.toIso8601String(),
    'checkOut': checkOut.toIso8601String(),
    'guestCount': guestCount,
    'status': status.name,
    'notes': notes,
    'paymentMethod': paymentMethod.apiValue,
    'paymentReference': paymentReference,
  };

  factory ResortReservation.fromJson(Map<String, dynamic> json) =>
      ResortReservation(
        id: json['id'].toString(),
        guestName: json['guestName'] as String,
        phone: json['phone'] as String,
        roomId: json['roomId'].toString(),
        checkIn: DateTime.parse(json['checkIn'] as String),
        checkOut: DateTime.parse(json['checkOut'] as String),
        guestCount: (json['guestCount'] as num).toInt(),
        status: ReservationStatus.values.byName(json['status'] as String),
        notes: json['notes'] as String? ?? '',
        paymentMethod: paymentMethodFromApi(
          json['paymentMethod'] as String? ?? 'cash',
        ),
        paymentReference: json['paymentReference'] as String? ?? '',
      );
}
