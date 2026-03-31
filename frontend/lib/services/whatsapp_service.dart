// lib/services/whatsapp_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants.dart';

class WhatsAppService {
  static String get _botUrl {
    final base = AppConstants.baseUrl;
    return base.endsWith('/') ? base.substring(0, base.length - 1) : base;
  }

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'x-api-key':    AppConstants.apiKey,
  };

  static String _fullPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 10) return digits;
    return '91$digits';
  }

  // ── MSG 1: confirm_parked template ──────────────────────────
  // {{1}}=carNumber, {{2}}=parkingLocation, {{3}}=driverName, {{4}}=slotMins
  static Future<bool> sendParked({
    required String phone,
    required String carNumber,
    required String driverName,
    required int    slotMins,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_botUrl/send-messages'),
        headers: _headers,
        body: jsonEncode({
          'phone':        _fullPhone(phone),
          'type':         'template',
          'templateName': 'confirm_parked',
          'bodyParams':   [
            carNumber,
            'Madras Square, Chennai',
            driverName,
            slotMins.toString(),
          ],
        }),
      ).timeout(const Duration(seconds: 30));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ── Get OTP options (NO WhatsApp message) ───────────────────
  static Future<Map<String, dynamic>?> getOtpOptions({
    required String phone,
    required String carNumber,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_botUrl/get-otp'),
        headers: _headers,
        body: jsonEncode({
          'phone':     _fullPhone(phone),
          'carNumber': carNumber,
        }),
      ).timeout(const Duration(seconds: 30));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Wrong OTP — get new circles + notify guest ──────────────
  static Future<Map<String, dynamic>?> reportWrongOtp({
    required String phone,
    required String carNumber,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_botUrl/wrong-otp'),
        headers: _headers,
        body: jsonEncode({
          'phone':     _fullPhone(phone),
          'carNumber': carNumber,
        }),
      ).timeout(const Duration(seconds: 30));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── MSG 3: end template ─────────────────────────────────────
  // v2, v3, v4 ignored — server picks randomly
  static Future<bool> verifyOtpAndDeliver({
    required String phone,
    required String otp,
    required String docId,
    required String v2,
    required String v3,
    required String v4,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_botUrl/verify-otp'),
        headers: _headers,
        body: jsonEncode({
          'phone': _fullPhone(phone),
          'otp':   otp,
          'docId': docId,
        }),
      ).timeout(const Duration(seconds: 30));
      if (res.statusCode == 200) {
        return jsonDecode(res.body)['success'] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> sendParkingConfirmed({
    required String phone,
    required String vehicleNumber,
    required String parkingLocation,
    required String slot,
  }) async {}
}