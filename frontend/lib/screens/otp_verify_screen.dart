// lib/screens/otp_verify_screen.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/parking_model.dart';
import '../services/api_service.dart';
import '../services/whatsapp_service.dart';
import 'home_screen.dart' show WotikoButton;

class OtpVerifyScreen extends StatefulWidget {
  final ParkingModel car;
  final Map<String, dynamic>? otpData;

  const OtpVerifyScreen({
    super.key,
    required this.car,
    this.otpData,
  });
  @override
  State<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends State<OtpVerifyScreen> {
  late List<String> _otpOptions;
  late int _correctIndex;
  int? _selectedIndex;
  bool _delivering = false;

  @override
  void initState() {
    super.initState();
    _buildOtpOptions();
  }

  void _buildOtpOptions() {
    if (widget.otpData != null) {
      final serverOtp     = widget.otpData!['otp']?.toString() ?? '';
      final serverOptions = widget.otpData!['options'];
      if (serverOtp.isNotEmpty &&
          serverOptions is List &&
          serverOptions.length == 3) {
        _otpOptions   = serverOptions.map((e) => e.toString()).toList();
        _correctIndex = _otpOptions.indexOf(serverOtp);
        if (_correctIndex == -1) _correctIndex = 0;
        return;
      }
    }
    final rng     = Random();
    final realOtp = (10 + rng.nextInt(90)).toString();
    final fakes   = <String>[];
    while (fakes.length < 2) {
      final fake = (10 + rng.nextInt(90)).toString();
      if (fake != realOtp && !fakes.contains(fake)) fakes.add(fake);
    }
    final options = [realOtp, fakes[0], fakes[1]]..shuffle(rng);
    _otpOptions   = options;
    _correctIndex = options.indexOf(realOtp);
  }

  bool get _isCorrect =>
      _selectedIndex != null && _selectedIndex == _correctIndex;

  Future<void> _onDeliver() async {
    if (!_isCorrect) return;
    setState(() => _delivering = true);

    final success = await WhatsAppService.verifyOtpAndDeliver(
      phone: widget.car.guestPhone,
      otp:   _otpOptions[_correctIndex],
      docId: widget.car.id,
    );

    if (!success) {
      await ApiService().updateStatus(widget.car.id, 'delivered');
    }

    setState(() => _delivering = false);
    if (!mounted) return;

    // Navigate to final handover screen
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => HandoverSuccessScreen(
          vehicleNumber: widget.car.vehicleNumber,
        )));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: Column(
          children: [

            // Cancel Handover — 10px regular top-left
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.arrow_back,
                        color: Colors.white, size: 14),
                    const SizedBox(width: 4),
                    Text('Cancel Handover',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w400)),
                  ],
                ),
              ),
            ),

            const Spacer(),

            // Handover Car — 20px semibold
            Text('Handover Car',
                style: GoogleFonts.instrumentSans(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600)),

            const SizedBox(height: 20),

            // Plate — width 115px height 40px
            Container(
              width: 115, height: 40,
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Colors.black26, width: 1.5),
                  bottom: BorderSide(color: Colors.black26, width: 1.5),
                  left: BorderSide(color: Colors.black26, width: 1.5),
                  right: BorderSide(color: Colors.black26, width: 1.5),
                ),
              ),
              child: Row(children: [
                Container(
                  width: 30, height: 40,
                  color: const Color(0xFF003399),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.circle_outlined,
                            color: Colors.white, size: 7),
                        Text('IND',
                            style: GoogleFonts.instrumentSans(
                                color: Colors.white,
                                fontSize: 6,
                                fontWeight: FontWeight.bold)),
                      ]),
                ),
                Expanded(
                  child: Center(
                    child: Text(widget.car.vehicleNumber,
                        style: GoogleFonts.instrumentSans(
                            color: Colors.black,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1)),
                  ),
                ),
              ]),
            ),

            const SizedBox(height: 36),

            // Guest will share code — 14px regular
            Text('Guest will share code',
                style: GoogleFonts.instrumentSans(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w400)),

            const SizedBox(height: 28),

            // 3 OTP circles
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                final isSelected        = _selectedIndex == i;
                final isCorrectSelected = isSelected && i == _correctIndex;

                return GestureDetector(
                  onTap: () => setState(() => _selectedIndex = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 14),
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isCorrectSelected
                            ? const Color(0xFF10BE81)
                            : isSelected
                                ? Colors.red.shade400
                                : Colors.white30,
                        width: isSelected ? 2.5 : 1.5,
                      ),
                      color: isSelected
                          ? (isCorrectSelected
                              ? const Color(0xFF10BE81).withOpacity(0.12)
                              : Colors.red.withOpacity(0.08))
                          : Colors.transparent,
                    ),
                    child: Center(
                      child: Text(_otpOptions[i],
                          style: GoogleFonts.instrumentSans(
                              color: isCorrectSelected
                                  ? const Color(0xFF10BE81)
                                  : Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                );
              }),
            ),

            if (_selectedIndex != null && !_isCorrect) ...[
              const SizedBox(height: 16),
              Text('Wrong code — ask guest again',
                  style: GoogleFonts.instrumentSans(
                      color: Colors.red, fontSize: 13)),
            ],

            const Spacer(),

            // Deliver button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: WotikoButton(
                label: 'Deliver',
                loading: _delivering,
                onTap: (_isCorrect && !_delivering) ? _onDeliver : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// HANDOVER SUCCESS SCREEN — screenshot 9
// ═══════════════════════════════════════════════════════════
class HandoverSuccessScreen extends StatelessWidget {
  final String vehicleNumber;
  const HandoverSuccessScreen({super.key, required this.vehicleNumber});

  String _completedTime() {
    final now = TimeOfDay.now();
    final h   = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final m   = now.minute.toString().padLeft(2, '0');
    final a   = now.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $a';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),

            // Tick mark — 96×96
            const Icon(Icons.check,
                color: Color(0xFF10BE81), size: 96),

            const SizedBox(height: 24),

            // Handover successful — 20px semibold
            Text('Handover successful',
                style: GoogleFonts.instrumentSans(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600)),

            const SizedBox(height: 24),

            // Plate — 211×70
            Container(
              width: 211, height: 70,
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Colors.black26, width: 2),
                  bottom: BorderSide(color: Colors.black26, width: 2),
                  left: BorderSide(color: Colors.black26, width: 2),
                  right: BorderSide(color: Colors.black26, width: 2),
                ),
              ),
              child: Row(children: [
                Container(
                  width: 52, height: 70,
                  color: const Color(0xFF003399),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.circle_outlined,
                            color: Colors.white, size: 10),
                        const SizedBox(height: 2),
                        Text('IND',
                            style: GoogleFonts.instrumentSans(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.bold)),
                      ]),
                ),
                Expanded(
                  child: Center(
                    child: Text(vehicleNumber,
                        style: GoogleFonts.instrumentSans(
                            color: Colors.black,
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 3)),
                  ),
                ),
              ]),
            ),

            const SizedBox(height: 24),

            // Car returned to guest — 18px medium
            Text('Car returned to guest',
                style: GoogleFonts.instrumentSans(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w500)),

            const SizedBox(height: 16),

            // Completed at — 14px regular
            Text('Completed at ${_completedTime()}',
                style: GoogleFonts.instrumentSans(
                    color: Colors.white54,
                    fontSize: 14,
                    fontWeight: FontWeight.w400)),

            const Spacer(flex: 2),

            // Back to Home
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: WotikoButton(
                label: 'Back to Home',
                onTap: () =>
                    Navigator.popUntil(context, (r) => r.isFirst),
              ),
            ),
          ],
        ),
      ),
    );
  }
}