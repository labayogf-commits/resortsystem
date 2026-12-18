import 'package:flutter/material.dart';

import '../models/reservation.dart';

String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

String formatPeso(double amount) => '₱${amount.toStringAsFixed(0)}';

class BookingStatusBadge extends StatelessWidget {
  const BookingStatusBadge({required this.status, super.key});

  final ReservationStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      ReservationStatus.pending => Colors.orange.shade800,
      ReservationStatus.confirmed => Colors.blue.shade800,
      ReservationStatus.checkedIn => Colors.green.shade800,
      ReservationStatus.checkedOut => Colors.grey.shade700,
      ReservationStatus.cancelled => Colors.red.shade800,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
