import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/reservation.dart';
import '../models/billing_invoice.dart';
import '../models/room.dart';
import '../models/service_request.dart';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class GuestProfile {
  const GuestProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.token,
  });
  final int id;
  final String fullName;
  final String email;
  final String phone;
  final String token;
}

class AdminProfile {
  const AdminProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.token,
  });
  final int id;
  final String fullName;
  final String email;
  final String token;
}

class SignInResult {
  const SignInResult({required this.role, this.guest, this.admin});
  final String role;
  final GuestProfile? guest;
  final AdminProfile? admin;
}

class ResortApi {
  ResortApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _configuredUrl = String.fromEnvironment('API_BASE_URL');

  String get _baseUrl => _configuredUrl.isNotEmpty
      ? _configuredUrl.replaceFirst(RegExp(r'/$'), '')
      : kIsWeb
      ? 'https://resortsystem.onrender.com/api/v1'
      : 'https://resortsystem.onrender.com/api/v1';

  Future<GuestProfile> guestAuth({
    required String action,
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async {
    final data = <String, Object?>{
      'action': action,
      'email': email,
      'password': password,
    };
    if (fullName != null) data['fullName'] = fullName;
    if (phone != null) data['phone'] = phone;
    final result =
        await _request('POST', 'guest_auth.php', body: data)
            as Map<String, dynamic>;
    final guest = result['guest'] as Map<String, dynamic>;
    return GuestProfile(
      id: (guest['id'] as num).toInt(),
      fullName: guest['fullName'] as String,
      email: guest['email'] as String,
      phone: guest['phone'] as String,
      token: result['token'] as String,
    );
  }

  Future<AdminProfile> adminAuth({
    required String action,
    required String email,
    required String password,
    String? fullName,
  }) async {
    final body = <String, Object?>{
      'action': action,
      'email': email,
      'password': password,
    };
    if (fullName != null) body['fullName'] = fullName;
    final result =
        await _request('POST', 'admin_auth.php', body: body)
            as Map<String, dynamic>;
    final admin = result['admin'] as Map<String, dynamic>;
    return AdminProfile(
      id: (admin['id'] as num).toInt(),
      fullName: admin['fullName'] as String,
      email: admin['email'] as String,
      token: result['token'] as String,
    );
  }

  Future<SignInResult> signIn({
    required String email,
    required String password,
  }) async {
    final result =
        await _request(
              'POST',
              'sign_in.php',
              body: {'email': email, 'password': password},
            )
            as Map<String, dynamic>;
    final profile = result['profile'] as Map<String, dynamic>;
    final token = result['token'] as String;
    if (result['role'] == 'admin') {
      return SignInResult(
        role: 'admin',
        admin: AdminProfile(
          id: (profile['id'] as num).toInt(),
          fullName: profile['fullName'] as String,
          email: profile['email'] as String,
          token: token,
        ),
      );
    }
    return SignInResult(
      role: 'guest',
      guest: GuestProfile(
        id: (profile['id'] as num).toInt(),
        fullName: profile['fullName'] as String,
        email: profile['email'] as String,
        phone: profile['phone'] as String,
        token: token,
      ),
    );
  }

  Future<Map<String, dynamic>> fetchAdminAnalytics(String token) async =>
      await _request('GET', 'admin_analytics.php', bearerToken: token)
          as Map<String, dynamic>;

  Future<List<BillingInvoice>> fetchInvoices(String adminToken) async {
    final rows = await _request('GET', 'billing.php', bearerToken: adminToken);
    return (rows as List<dynamic>)
        .map((row) => BillingInvoice.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<BillingInvoice> updateInvoicePaymentStatus({
    required String invoiceId,
    required InvoicePaymentStatus paymentStatus,
    required String adminToken,
  }) async {
    final row = await _request(
      'PATCH',
      'billing.php?id=$invoiceId',
      body: {'paymentStatus': paymentStatus.name},
      bearerToken: adminToken,
    );
    return BillingInvoice.fromJson(row as Map<String, dynamic>);
  }

  Future<List<ResortRoom>> fetchRooms() async {
    final rows = await _request('GET', 'rooms.php');
    return (rows as List<dynamic>)
        .map((row) => ResortRoom.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<List<ResortReservation>> fetchReservations() async {
    final rows = await _request('GET', 'reservations.php');
    return (rows as List<dynamic>)
        .map((row) => ResortReservation.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<List<ResortServiceRequest>> fetchServiceRequests(
    String adminToken,
  ) async {
    final rows = await _request(
      'GET',
      'service_requests.php',
      bearerToken: adminToken,
    );
    return (rows as List<dynamic>)
        .map(
          (row) => ResortServiceRequest.fromJson(row as Map<String, dynamic>),
        )
        .toList();
  }

  Future<ResortServiceRequest> createServiceRequest({
    required String guestToken,
    required String category,
    required String details,
    String? roomName,
  }) async {
    final row = await _request(
      'POST',
      'service_requests.php',
      bearerToken: guestToken,
      body: {'category': category, 'details': details, 'roomName': roomName},
    );
    return ResortServiceRequest.fromJson(row as Map<String, dynamic>);
  }

  Future<ResortServiceRequest> updateServiceRequestStatus({
    required String id,
    required ServiceRequestStatus status,
    required String adminToken,
  }) async {
    final row = await _request(
      'PATCH',
      'service_requests.php?id=$id',
      body: {'status': status.name},
      bearerToken: adminToken,
    );
    return ResortServiceRequest.fromJson(row as Map<String, dynamic>);
  }

  Future<ResortRoom> createRoom({
    required String name,
    required String category,
    required int capacity,
    required double rate,
  }) async {
    final row = await _request(
      'POST',
      'rooms.php',
      body: {
        'name': name,
        'category': category,
        'capacity': capacity,
        'nightlyRate': rate,
      },
    );
    return ResortRoom.fromJson(row as Map<String, dynamic>);
  }

  Future<ResortRoom> updateRoom(ResortRoom room) async {
    final row = await _request(
      'PUT',
      'rooms.php?id=${room.id}',
      body: {
        'name': room.name,
        'category': room.category,
        'capacity': room.capacity,
        'nightlyRate': room.nightlyRate,
        'isActive': room.isActive,
      },
    );
    return ResortRoom.fromJson(row as Map<String, dynamic>);
  }

  Future<ResortRoom> setRoomAvailability(ResortRoom room, bool isActive) async {
    final row = await _request(
      'PATCH',
      'rooms.php?id=${room.id}',
      body: {'isActive': isActive},
    );
    return ResortRoom.fromJson(row as Map<String, dynamic>);
  }

  Future<void> deleteRoom(String roomId) async {
    await _request('DELETE', 'rooms.php?id=$roomId');
  }

  Future<ResortReservation> createReservation({
    required String guestName,
    required String phone,
    required String roomId,
    required DateTime checkIn,
    required DateTime checkOut,
    required int guestCount,
    required String notes,
    required String paymentMethod,
    required String paymentReference,
  }) async {
    final row = await _request(
      'POST',
      'reservations.php',
      body: {
        'guestName': guestName,
        'phone': phone,
        'roomId': int.parse(roomId),
        'checkIn': _dateOnly(checkIn),
        'checkOut': _dateOnly(checkOut),
        'guestCount': guestCount,
        'notes': notes,
        'paymentMethod': paymentMethod,
        'paymentReference': paymentReference,
      },
    );
    return ResortReservation.fromJson(row as Map<String, dynamic>);
  }

  Future<ResortReservation> updateReservationStatus(
    String id,
    ReservationStatus status,
    String adminToken,
  ) async {
    final row = await _request(
      'PATCH',
      'reservations.php?id=$id',
      body: {'status': status.name},
      bearerToken: adminToken,
    );
    return ResortReservation.fromJson(row as Map<String, dynamic>);
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
    String? bearerToken,
  }) async {
    final uri = Uri.parse('$_baseUrl/$path');
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (bearerToken != null) headers['Authorization'] = 'Bearer $bearerToken';
    late final http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
          break;
        case 'POST':
          response = await _client
              .post(uri, headers: headers, body: jsonEncode(body))
              .timeout(const Duration(seconds: 15));
          break;
        case 'PUT':
          response = await _client
              .put(uri, headers: headers, body: jsonEncode(body))
              .timeout(const Duration(seconds: 15));
          break;
        case 'PATCH':
          response = await _client
              .patch(uri, headers: headers, body: jsonEncode(body))
              .timeout(const Duration(seconds: 15));
          break;
        case 'DELETE':
          response = await _client
              .delete(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
          break;
        default:
          throw ApiException('Unsupported API request.');
      }
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(
        'Hindi maabot ang PHP API sa $uri. Sa totoong cellphone, palitan ang localhost/10.0.2.2 ng LAN IP ng computer at tiyaking iisang Wi-Fi ang gamit. Simulan din ang Apache at MySQL sa XAMPP.',
      );
    }

    dynamic decoded;
    try {
      decoded = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body);
    } on FormatException {
      throw ApiException(
        'Hindi valid JSON ang sagot ng API (${response.statusCode}).',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map<String, dynamic>
          ? decoded['message']
          : null;
      throw ApiException(
        message?.toString() ?? 'API error ${response.statusCode}.',
      );
    }
    return decoded is Map<String, dynamic> && decoded.containsKey('data')
        ? decoded['data']
        : decoded;
  }

  String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
