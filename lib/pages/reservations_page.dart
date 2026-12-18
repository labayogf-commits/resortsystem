import 'package:flutter/material.dart';

import '../models/reservation.dart';
import '../models/room.dart';
import '../state/resort_controller.dart';
import '../widgets/app_format.dart';

Future<bool> showNewBookingDialog(
  BuildContext context,
  ResortController controller, {
  String? initialRoomId,
  String? guestName,
  String? phone,
}) async {
  final draft = await showDialog<_BookingDraft>(
    context: context,
    builder: (_) => _BookingFormDialog(
      rooms: controller.rooms.where((room) => room.isActive).toList(),
      initialRoomId: initialRoomId,
      guestName: guestName,
      phone: phone,
    ),
  );
  if (draft == null) return false;
  try {
    await controller.addReservation(
      guestName: draft.guestName,
      phone: draft.phone,
      roomId: draft.roomId,
      checkIn: draft.checkIn,
      checkOut: draft.checkOut,
      guestCount: draft.guestCount,
      notes: draft.notes,
      paymentMethod: draft.paymentMethod.apiValue,
      paymentReference: draft.paymentReference,
    );
    return true;
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
    return false;
  }
}

class ReservationsPage extends StatefulWidget {
  const ReservationsPage({required this.controller, this.adminToken, super.key});

  final ResortController controller;
  final String? adminToken;

  @override
  State<ReservationsPage> createState() => _ReservationsPageState();
}

class _ReservationsPageState extends State<ReservationsPage> {
  ReservationStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final bookings =
        widget.controller.reservations
            .where((booking) => _filter == null || booking.status == _filter)
            .toList()
          ..sort((a, b) => b.checkIn.compareTo(a.checkIn));
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: 12,
                spacing: 12,
                children: [
                  Text(
                    'Bookings',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed:
                        widget.controller.rooms
                            .where((room) => room.isActive)
                            .isEmpty
                        ? null
                        : _createBooking,
                    icon: const Icon(Icons.add),
                    label: const Text('New booking'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _filter == null,
                    onSelected: (_) => setState(() => _filter = null),
                  ),
                  for (final status in ReservationStatus.values)
                    ChoiceChip(
                      label: Text(status.label),
                      selected: _filter == status,
                      onSelected: (_) => setState(() => _filter = status),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (bookings.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Walang reservation na tumutugma sa filter.'),
                  ),
                )
              else
                ...bookings.map(
                  (booking) => _BookingCard(
                    booking: booking,
                    room: widget.controller.roomById(booking.roomId),
                    canApprove: widget.adminToken != null,
                    onStatusChanged: (status) => _updateStatus(booking, status),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createBooking() async {
    await showNewBookingDialog(context, widget.controller);
  }

  Future<void> _updateStatus(
    ResortReservation booking,
    ReservationStatus status,
  ) async {
    try {
      final adminToken = widget.adminToken;
      if (adminToken == null) return;
      await widget.controller.updateReservationStatus(
        booking,
        status,
        adminToken,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.room,
    required this.canApprove,
    required this.onStatusChanged,
  });

  final ResortReservation booking;
  final ResortRoom? room;
  final bool canApprove;
  final ValueChanged<ReservationStatus> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final blockWidth = constraints.maxWidth < 340
            ? constraints.maxWidth - 40
            : 250.0;
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 16,
              spacing: 24,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: blockWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.guestName,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        booking.phone,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: blockWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(room?.name ?? 'Room removed'),
                      Text(
                        '${formatDate(booking.checkIn)} – ${formatDate(booking.checkOut)} · ${booking.nights} nights',
                        style: const TextStyle(color: Colors.black54),
                      ),
                      Text(
                        'Payment: ${booking.paymentMethod.label}${booking.paymentReference.isEmpty ? '' : ' · Ref ${booking.paymentReference}'}',
                        style: const TextStyle(color: Colors.black54),
                      ),
                      if (booking.status == ReservationStatus.pending)
                        const Text(
                          'Awaiting admin approval',
                          style: TextStyle(
                            color: Colors.deepOrange,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  '${booking.guestCount} guests · ${booking.nights} nights',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (canApprove && booking.status == ReservationStatus.pending)
                  FilledButton.icon(
                    onPressed: () =>
                        onStatusChanged(ReservationStatus.confirmed),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Approve'),
                  ),
                DropdownButton<ReservationStatus>(
                  value: booking.status,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final status in ReservationStatus.values)
                      DropdownMenuItem(
                        value: status,
                        child: Text(status.label),
                      ),
                  ],
                  onChanged: canApprove
                      ? (status) {
                          if (status != null) onStatusChanged(status);
                        }
                      : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BookingDraft {
  const _BookingDraft({
    required this.guestName,
    required this.phone,
    required this.roomId,
    required this.checkIn,
    required this.checkOut,
    required this.guestCount,
    required this.notes,
    required this.paymentMethod,
    required this.paymentReference,
  });

  final String guestName;
  final String phone;
  final String roomId;
  final DateTime checkIn;
  final DateTime checkOut;
  final int guestCount;
  final String notes;
  final PaymentMethod paymentMethod;
  final String paymentReference;
}

class _BookingFormDialog extends StatefulWidget {
  const _BookingFormDialog({
    required this.rooms,
    this.initialRoomId,
    this.guestName,
    this.phone,
  });

  final List<ResortRoom> rooms;
  final String? initialRoomId;
  final String? guestName;
  final String? phone;

  @override
  State<_BookingFormDialog> createState() => _BookingFormDialogState();
}

class _BookingFormDialogState extends State<_BookingFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _notes = TextEditingController();
  final _paymentReference = TextEditingController();
  late String _roomId;
  late DateTime _checkIn;
  late DateTime _checkOut;
  int _guestCount = 1;
  PaymentMethod _paymentMethod = PaymentMethod.cash;

  @override
  void initState() {
    super.initState();
    _roomId = widget.rooms.any((room) => room.id == widget.initialRoomId)
        ? widget.initialRoomId!
        : widget.rooms.first.id;
    _name.text = widget.guestName ?? '';
    _phone.text = widget.phone ?? '';
    final now = DateTime.now();
    _checkIn = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(const Duration(days: 1));
    _checkOut = _checkIn.add(const Duration(days: 1));
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _notes.dispose();
    _paymentReference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedRoom = widget.rooms.firstWhere((room) => room.id == _roomId);
    final today = DateTime.now();
    final firstDate = DateTime(today.year, today.month, today.day);
    return AlertDialog(
      title: const Text('New reservation'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Guest name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter the guest name.'
                      : null,
                ),
                TextFormField(
                  controller: _phone,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                  keyboardType: TextInputType.phone,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a contact number.'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _roomId,
                  decoration: const InputDecoration(labelText: 'Room'),
                  items: [
                    for (final room in widget.rooms)
                      DropdownMenuItem(
                        value: room.id,
                        child: Text(
                          '${room.name} · ${formatPeso(room.nightlyRate)}/night',
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _roomId = value!;
                    final nextRoom = widget.rooms.firstWhere(
                      (room) => room.id == value,
                    );
                    if (_guestCount > nextRoom.capacity) {
                      _guestCount = nextRoom.capacity;
                    }
                  }),
                ),
                DropdownButtonFormField<int>(
                  initialValue: _guestCount,
                  decoration: const InputDecoration(labelText: 'Guests'),
                  items: [
                    for (var i = 1; i <= selectedRoom.capacity; i++)
                      DropdownMenuItem(value: i, child: Text('$i')),
                  ],
                  onChanged: (value) =>
                      setState(() => _guestCount = value ?? 1),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final range = await showDateRangePicker(
                      context: context,
                      firstDate: firstDate,
                      lastDate: DateTime(firstDate.year + 3),
                      initialDateRange: DateTimeRange(
                        start: _checkIn,
                        end: _checkOut,
                      ),
                    );
                    if (range != null) {
                      setState(() {
                        _checkIn = range.start;
                        _checkOut = range.end;
                      });
                    }
                  },
                  icon: const Icon(Icons.date_range),
                  label: Text(
                    '${formatDate(_checkIn)} – ${formatDate(_checkOut)}',
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Estimated total: ${formatPeso(selectedRoom.nightlyRate * _checkOut.difference(_checkIn).inDays.toDouble())}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<PaymentMethod>(
                  initialValue: _paymentMethod,
                  decoration: const InputDecoration(
                    labelText: 'Payment method',
                  ),
                  items: [
                    for (final method in PaymentMethod.values)
                      DropdownMenuItem(
                        value: method,
                        child: Text(method.label),
                      ),
                  ],
                  onChanged: (value) => setState(
                    () => _paymentMethod = value ?? PaymentMethod.cash,
                  ),
                ),
                if (_paymentMethod != PaymentMethod.cash) ...[
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _paymentReference,
                    decoration: const InputDecoration(
                      labelText: 'Payment reference (optional)',
                      helperText:
                          'You may add the transaction reference after payment.',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'The reservation stays pending until approved by the admin. Payment instructions will be confirmed by the resort.',
                  ),
                ),
                TextFormField(
                  controller: _notes,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save booking')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _BookingDraft(
        guestName: _name.text.trim(),
        phone: _phone.text.trim(),
        roomId: _roomId,
        checkIn: _checkIn,
        checkOut: _checkOut,
        guestCount: _guestCount,
        notes: _notes.text.trim(),
        paymentMethod: _paymentMethod,
        paymentReference: _paymentReference.text.trim(),
      ),
    );
  }
}
