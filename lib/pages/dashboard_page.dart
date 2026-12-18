import 'package:flutter/material.dart';

import '../models/reservation.dart';
import '../state/resort_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_format.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    required this.controller,
    required this.onBrowseRooms,
    required this.onRequestService,
    required this.onOpenReservations,
    super.key,
  });

  final ResortController controller;
  final VoidCallback onBrowseRooms;
  final VoidCallback onRequestService;
  final VoidCallback onOpenReservations;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    bool isToday(DateTime date) =>
        date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
    bool isActiveStay(ResortReservation booking) =>
        booking.status == ReservationStatus.confirmed ||
        booking.status == ReservationStatus.checkedIn;

    final arrivals = controller.reservations
        .where((booking) => isToday(booking.checkIn) && isActiveStay(booking))
        .length;
    final departures = controller.reservations
        .where((booking) => isToday(booking.checkOut) && isActiveStay(booking))
        .length;
    final activeGuests = controller.reservations
        .where((booking) => booking.status == ReservationStatus.checkedIn)
        .fold<int>(0, (total, booking) => total + booking.guestCount);
    final occupiedRooms = controller.reservations.where((booking) {
      final start = DateTime(
        booking.checkIn.year,
        booking.checkIn.month,
        booking.checkIn.day,
      );
      final end = DateTime(
        booking.checkOut.year,
        booking.checkOut.month,
        booking.checkOut.day,
      );
      return !today.isBefore(start) &&
          today.isBefore(end) &&
          isActiveStay(booking);
    }).length;
    final occupancy = controller.rooms.isEmpty
        ? 0
        : (occupiedRooms * 100 / controller.rooms.length).round().clamp(0, 100);
    final upcoming =
        controller.reservations
            .where(
              (booking) =>
                  booking.status != ReservationStatus.cancelled &&
                  booking.checkOut.isAfter(today),
            )
            .toList()
          ..sort((a, b) => a.checkIn.compareTo(b.checkIn));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _WelcomeBanner(
                occupancy: occupancy,
                arrivals: arrivals,
                departures: departures,
                onBrowseRooms: onBrowseRooms,
                onRequestService: onRequestService,
              ),
              const SizedBox(height: 28),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cardWidth = constraints.maxWidth >= 650
                      ? (constraints.maxWidth - 18) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: 18,
                    runSpacing: 18,
                    children: [
                      _MetricCard(
                        width: cardWidth,
                        title: 'Total Rooms',
                        value:
                            '${controller.activeRoomCount} / ${controller.rooms.length}',
                        detail:
                            '${controller.activeRoomCount} rooms ready for guests',
                        icon: Icons.apartment_rounded,
                        tint: const Color(0xFF08B7D4),
                      ),
                      _MetricCard(
                        width: cardWidth,
                        title: 'Active Guests',
                        value: '$activeGuests',
                        detail: 'currently checked in',
                        icon: Icons.groups_2_outlined,
                        tint: const Color(0xFF6557F5),
                      ),
                      _MetricCard(
                        width: cardWidth,
                        title: 'Pending Bookings',
                        value: '${controller.pendingCount}',
                        detail: 'awaiting confirmation',
                        icon: Icons.schedule_rounded,
                        tint: const Color(0xFFF39A25),
                      ),
                      _MetricCard(
                        width: cardWidth,
                        title: 'Arrivals Today',
                        value: '$arrivals',
                        detail: '$departures check-outs scheduled',
                        icon: Icons.login_rounded,
                        tint: const Color(0xFF13B889),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Upcoming reservations',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onOpenReservations,
                    icon: const Icon(Icons.arrow_forward, size: 17),
                    label: const Text('Manage bookings'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (upcoming.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.event_available_outlined,
                          color: AppTheme.blue,
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Text('Wala pang paparating na reservation.'),
                        ),
                        TextButton(
                          onPressed: onOpenReservations,
                          child: const Text('Open bookings'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final booking in upcoming.take(5))
                        ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.blue.withValues(
                              alpha: 0.09,
                            ),
                            foregroundColor: AppTheme.blue,
                            child: Text(
                              booking.guestName.isEmpty
                                  ? '?'
                                  : booking.guestName[0].toUpperCase(),
                            ),
                          ),
                          title: Text(
                            booking.guestName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${controller.roomById(booking.roomId)?.name ?? 'Room removed'} · ${formatDate(booking.checkIn)} – ${formatDate(booking.checkOut)}',
                          ),
                          trailing: BookingStatusBadge(status: booking.status),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({
    required this.occupancy,
    required this.arrivals,
    required this.departures,
    required this.onBrowseRooms,
    required this.onRequestService,
  });

  final int occupancy;
  final int arrivals;
  final int departures;
  final VoidCallback onBrowseRooms;
  final VoidCallback onRequestService;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 30),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xFF33328F),
                  Color(0xFF07596D),
                  Color(0xFF111B31),
                ],
                stops: [0, 0.56, 1],
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.cyan.withValues(alpha: 0.17),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppTheme.cyan.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Text(
                      'LUXURY ISLAND SANCTUARY',
                      style: TextStyle(
                        color: Color(0xFF54E3F4),
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 17),
                  Text(
                    'Welcome back, Resort Manager',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text.rich(
                    TextSpan(
                      style: const TextStyle(
                        color: Color(0xFFD3E2F3),
                        height: 1.5,
                        fontSize: 14,
                      ),
                      children: [
                        const TextSpan(text: 'Current occupancy stands at '),
                        TextSpan(
                          text: '$occupancy%',
                          style: const TextStyle(
                            color: Color(0xFF42D8E9),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        TextSpan(
                          text:
                              '. $arrivals check-ins and $departures check-outs scheduled for today. Activity is based on current reservations.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: onBrowseRooms,
                        icon: const Icon(Icons.search_rounded, size: 18),
                        label: const Text('Browse Available Rooms'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.cyan,
                          foregroundColor: const Color(0xFF062B3B),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: onRequestService,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Request Service'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF7895B5)),
                          backgroundColor: Colors.white.withValues(alpha: 0.1),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _BannerDotsPainter()),
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerDotsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF75D7F5).withValues(alpha: 0.17);
    for (var x = size.width * 0.55; x < size.width; x += 18) {
      for (var y = 12.0; y < size.height; y += 18) {
        final fade =
            1 - ((x - size.width * 0.55) / (size.width * 0.45)).clamp(0.0, 0.8);
        paint.color = const Color(0xFF75D7F5).withValues(alpha: 0.17 * fade);
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.title,
    required this.value,
    required this.detail,
    required this.icon,
    required this.tint,
  });

  final double width;
  final String title;
  final String value;
  final String detail;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(21),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).hintColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: tint, size: 22),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                detail,
                style: const TextStyle(
                  color: Color(0xFF06A97B),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
