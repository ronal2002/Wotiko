// lib/services/api_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants.dart';
import '../models/parking_model.dart';

class ApiService {
  final String _base = AppConstants.baseUrl;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept':       'application/json',
  };

  // ── Park a car ────────────────────────────────────────────
  Future<Map<String, dynamic>> parkCar(ParkingModel model) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/api/parking/park'),
        headers: _headers,
        body: jsonEncode(model.toJson()),
      ).timeout(const Duration(seconds: 30));
      return jsonDecode(res.body);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ── Get all cars ──────────────────────────────────────────
  Future<List<ParkingModel>> getAllCars() async {
    try {
      final res = await http.get(
        Uri.parse('$_base/api/parking/all'),
        headers: _headers,
      ).timeout(const Duration(seconds: 30));
      final body = jsonDecode(res.body);
      if (body['success'] == true) {
        return (body['data'] as List)
            .map((d) => ParkingModel.fromJson(d))
            .toList();
      }
      return [];
    } catch (_) { return []; }
  }

  // ── Check if phone has an active parked car ───────────────
  // Normalizes both stored and input phone to last 10 digits
  // so +91 9876543210 == 9876543210 == 919876543210
  Future<bool> hasActiveCarForPhone(String phone) async {
    // Strip everything except digits, keep last 10
    String normalize(String p) {
      final digits = p.replaceAll(RegExp(r'[^0-9]'), '');
      return digits.length > 10
          ? digits.substring(digits.length - 10)
          : digits;
    }

    const activeStatuses = ['parked', 'retrieve_requested', 'accepted'];
    final inputNorm = normalize(phone);

    try {
      // Fetch all cars directly
      final res = await http.get(
        Uri.parse('$_base/api/parking/all'),
        headers: _headers,
      ).timeout(const Duration(seconds: 30));

      final body = jsonDecode(res.body);

      if (body['success'] == true) {
        final list = body['data'] as List;
        for (final d in list) {
          final car = ParkingModel.fromJson(d);
          final storedNorm = normalize(car.guestPhone);
          if (storedNorm == inputNorm &&
              activeStatuses.contains(car.status)) {
            return true;
          }
        }
      }
    } catch (e) {
      // if API fails, allow parking
    }

    return false;
  }

  // ── Update status ─────────────────────────────────────────
  Future<Map<String, dynamic>> updateStatus(String id, String status) async {
    try {
      final res = await http.patch(
        Uri.parse('$_base/api/parking/$id/status'),
        headers: _headers,
        body: jsonEncode({'status': status}),
      ).timeout(const Duration(seconds: 30));
      return jsonDecode(res.body);
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // ── Get retrieve requests ─────────────────────────────────
  Future<List<ParkingModel>> getRetrieveRequests() async {
    try {
      final res = await http.get(
        Uri.parse('$_base/api/parking/retrieve-requests'),
        headers: _headers,
      ).timeout(const Duration(seconds: 30));
      final body = jsonDecode(res.body);
      if (body['success'] == true) {
        return (body['data'] as List)
            .map((d) => ParkingModel.fromJson(d))
            .toList();
      }
      return [];
    } catch (_) { return []; }
  }
}