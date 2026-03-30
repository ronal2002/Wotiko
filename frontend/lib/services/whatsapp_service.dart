// lib/services/whatsapp_service.dart
//
// WhatsApp message flow:
//   MSG 1 → template: welcome_parking      (after phone entry → Next)
//   MSG 2 → template: parked_confirmation  (after car parked → has Retrieve Car button)
//   MSG 3 → template: retrieval_progress   (auto: webhook when guest taps Retrieve Car)
//   MSG 4 → plain text OTP                 (dynamic via /car-ready endpoint)
//   MSG 5 → template: handover_complete    (after OTP verified → delivery confirmed)

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants.dart';

class WhatsAppService {
  static String get _botUrl {
    final base = AppConstants.baseUrl;
    return base.endsWith('/')
        ? base.substring(0, base.length - 1)
        : base;
  }

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
  };

  // ─────────────────────────────────────────────────────────
  // MSG 1 — welcome_parking
  // Sent after driver enters guest phone and taps Next
  // Guest gets: "Your vehicle has been received by our valet team"
  // ─────────────────────────────────────────────────────────
  static Future<bool> sendVehicleReceived(String phone) async {
    final fullPhone = _fullPhone(phone);
    try {
      final res = await http.post(
        Uri.parse('$_botUrl/send-messages'),
        headers: _headers,
        body: jsonEncode({
          'phone':        fullPhone,
          'type':         'template',
          'templateName': 'welcome_parking',
          'bodyParams':   [],
        }),
      ).timeout(const Duration(seconds: 30));
      print('📨 MSG1 (welcome_parking) → $fullPhone → ${res.statusCode}');
      return res.statusCode == 200;
    } catch (e) {
      print('❌ MSG1 error: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // MSG 2 — parked_confirmation
  // Sent after car is parked and saved to Firestore
  // Template params: [vehicleNumber, slot]
  // Guest sees "Retrieve Car" quick-reply button
  // ─────────────────────────────────────────────────────────
  static Future<bool> sendParkingConfirmed({
    required String phone,
    required String vehicleNumber,
    required String parkingLocation,
    required String slot,
  }) async {
    final fullPhone = _fullPhone(phone);
    try {
      final res = await http.post(
        Uri.parse('$_botUrl/send-messages'),
        headers: _headers,
        body: jsonEncode({
          'phone':        fullPhone,
          'type':         'template',
          'templateName': 'parked_confirmation',
          'bodyParams':   [vehicleNumber, slot],
        }),
      ).timeout(const Duration(seconds: 30));
      print('✅ MSG2 (parked_confirmation) → $fullPhone → ${res.statusCode}');
      return res.statusCode == 200;
    } catch (e) {
      print('❌ MSG2 error: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // MSG 3 — retrieval_progress  (AUTOMATIC — sent by server webhook)
  // Guest taps "Retrieve Car" → webhook fires → server sends this
  // Flutter Firestore listener fires instantly → popup appears
  // This is NOT called from Flutter directly
  // ─────────────────────────────────────────────────────────
  // (handled entirely in server.js → handleRetrieveCar())

  // ─────────────────────────────────────────────────────────
  // MSG 4 — Plain text OTP  (DYNAMIC — cannot be template)
  // Called when driver taps Verify on car details screen
  // Server generates OTP → sends as plain text to guest
  // Returns { otp, options: [opt1, opt2, opt3] } to Flutter
  // Driver sees 3 circles, guest sees OTP on their phone
  // ─────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>?> sendCarReady({
    required String phone,
    required String carNumber,
  }) async {
    final fullPhone = _fullPhone(phone);
    try {
      final res = await http.post(
        Uri.parse('$_botUrl/car-ready'),
        headers: _headers,
        body: jsonEncode({
          'phone':     fullPhone,
          'carNumber': carNumber,
        }),
      ).timeout(const Duration(seconds: 30));
      print('🔑 MSG4 (OTP text) → $fullPhone → ${res.statusCode}');
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('❌ MSG4 error: $e');
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────
  // MSG 5 — handover_complete
  // Called after driver selects correct OTP circle
  // Server validates OTP → sends handover_complete template
  // Template params: [venueName, carNumber]
  // Also updates Firestore status → delivered
  // ─────────────────────────────────────────────────────────
  static Future<bool> verifyOtpAndDeliver({
    required String phone,
    required String otp,
    required String docId,
  }) async {
    final fullPhone = _fullPhone(phone);
    try {
      final res = await http.post(
        Uri.parse('$_botUrl/verify-otp'),
        headers: _headers,
        body: jsonEncode({
          'phone': fullPhone,
          'otp':   otp,
          'docId': docId,
        }),
      ).timeout(const Duration(seconds: 30));
      print('✅ MSG5 (handover_complete) → $fullPhone → ${res.statusCode}');
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        return body['success'] == true;
      }
      return false;
    } catch (e) {
      print('❌ MSG5 error: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // Generic text message (for custom messages if needed)
  // ─────────────────────────────────────────────────────────
  static Future<bool> sendTextMessage({
    required String phone,
    required String message,
  }) async {
    final fullPhone = _fullPhone(phone);
    try {
      final res = await http.post(
        Uri.parse('$_botUrl/send-messages'),
        headers: _headers,
        body: jsonEncode({
          'phone':   fullPhone,
          'type':    'text',
          'message': message,
        }),
      ).timeout(const Duration(seconds: 30));
      print('📨 text → $fullPhone → ${res.statusCode}');
      return res.statusCode == 200;
    } catch (e) {
      print('❌ text error: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // Helper — ensure full international number
  // ─────────────────────────────────────────────────────────
  static String _fullPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 10) return digits;
    return '91$digits'; // default India
  }
}