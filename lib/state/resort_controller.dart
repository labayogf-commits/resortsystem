import 'package:flutter/foundation.dart';

import '../models/reservation.dart';
import '../models/room.dart';
import '../services/resort_api.dart';

class ResortController extends ChangeNotifier {
  ResortController(this._api);

  final ResortApi _api;
  List<ResortRoom> _rooms = [];
  List<ResortReservation> _reservations = [];
  bool isLoading = true;
  String? errorMessage;

  List<ResortRoom> get rooms => List.unmodifiable(_rooms);
  List<ResortReservation> get reservations => List.unmodifiable(_reservations);
  int get activeRoomCount => _rooms.where((room) => room.isActive).length;
  int get pendingCount => _reservations
      .where((booking) => booking.status == ReservationStatus.pending)
      .length;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final rooms = await _api.fetchRooms();
      final reservations = await _api.fetchReservations();
      _rooms = rooms;
      _reservations = reservations;
      _reservations.sort((a, b) => a.checkIn.compareTo(b.checkIn));
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  ResortRoom? roomById(String id) {
    for (final room in _rooms) {
      if (room.id == id) return room;
    }
    return null;
  }

  Future<void> saveRoom({
    ResortRoom? existing,
    required String name,
    required String category,
    required int capacity,
    required double rate,
  }) async {
    final saved = existing == null
        ? await _api.createRoom(
            name: name,
            category: category,
            capacity: capacity,
            rate: rate,
          )
        : await _api.updateRoom(
            existing.copyWith(
              name: name,
              category: category,
              capacity: capacity,
              nightlyRate: rate,
            ),
          );
    if (existing == null) {
      _rooms = [..._rooms, saved];
    } else {
      _rooms = _rooms
          .map((room) => room.id == existing.id ? saved : room)
          .toList();
    }
    notifyListeners();
  }

  Future<void> toggleRoomAvailability(ResortRoom room) async {
    final updated = await _api.setRoomAvailability(room, !room.isActive);
    _rooms = _rooms.map((item) => item.id == room.id ? updated : item).toList();
    notifyListeners();
  }

  Future<void> deleteRoom(ResortRoom room) async {
    await _api.deleteRoom(room.id);
    _rooms = _rooms.where((item) => item.id != room.id).toList();
    notifyListeners();
  }

  String? validateAvailability({
    required String roomId,
    required DateTime checkIn,
    required DateTime checkOut,
    required int guestCount,
    String? ignoreReservationId,
  }) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final start = DateTime(checkIn.year, checkIn.month, checkIn.day);
    final end = DateTime(checkOut.year, checkOut.month, checkOut.day);
    if (!end.isAfter(start)) {
      return 'Dapat pagkatapos ng check-in ang check-out.';
    }
    if (start.isBefore(todayDate)) {
      return 'Pumili ng petsa ngayon o sa hinaharap.';
    }
    if (guestCount < 1) return 'Kailangan ng kahit isang bisita.';
    final room = roomById(roomId);
    if (room == null || !room.isActive) {
      return 'Hindi available ang napiling kuwarto.';
    }
    if (guestCount > room.capacity) {
      return 'Hanggang ${room.capacity} bisita lang ang kayang tanggapin ng kuwartong ito.';
    }
    final overlaps = _reservations.any((booking) {
      if (booking.id == ignoreReservationId ||
          booking.roomId != roomId ||
          booking.status == ReservationStatus.cancelled) {
        return false;
      }
      return start.isBefore(booking.checkOut) && end.isAfter(booking.checkIn);
    });
    if (overlaps) return 'May booking na sa kuwartong ito sa napiling petsa.';
    return null;
  }

  Future<void> addReservation({
    required String guestName,
    required String phone,
    required String roomId,
    required DateTime checkIn,
    required DateTime checkOut,
    required int guestCount,
    String notes = '',
    required String paymentMethod,
    String paymentReference = '',
  }) async {
    final issue = validateAvailability(
      roomId: roomId,
      checkIn: checkIn,
      checkOut: checkOut,
      guestCount: guestCount,
    );
    if (issue != null) throw StateError(issue);
    final booking = await _api.createReservation(
      guestName: guestName,
      phone: phone,
      roomId: roomId,
      checkIn: checkIn,
      checkOut: checkOut,
      guestCount: guestCount,
      notes: notes,
      paymentMethod: paymentMethod,
      paymentReference: paymentReference,
    );
    _reservations = [..._reservations, booking]
      ..sort((a, b) => a.checkIn.compareTo(b.checkIn));
    notifyListeners();
  }

  Future<void> updateReservationStatus(
    ResortReservation booking,
    ReservationStatus status,
    String adminToken,
  ) async {
    if (status == ReservationStatus.confirmed) {
      final issue = validateAvailability(
        roomId: booking.roomId,
        checkIn: booking.checkIn,
        checkOut: booking.checkOut,
        guestCount: booking.guestCount,
        ignoreReservationId: booking.id,
      );
      if (issue != null) throw StateError(issue);
    }
    final updated = await _api.updateReservationStatus(
      booking.id,
      status,
      adminToken,
    );
    _reservations = _reservations
        .map((item) => item.id == booking.id ? updated : item)
        .toList();
    notifyListeners();
  }
}
