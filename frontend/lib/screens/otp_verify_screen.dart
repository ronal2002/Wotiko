// lib/screens/otp_verify_screen.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/parking_model.dart';
import '../services/api_service.dart';
import '../services/whatsapp_service.dart';
import 'home_screen.dart' show WotikoButton, WotikoPlate;

class OtpVerifyScreen extends StatefulWidget {
  final ParkingModel          car;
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
  late int          _correctIndex;
  int?              _selectedIndex;
  bool              _delivering  = false;
  bool              _wrongTapped = false;
  bool              _refreshing  = false;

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
    // Fallback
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

  bool get _deliverReady => _isCorrect && !_delivering;

  Future<void> _onCircleTap(int index) async {
    if (_delivering || _refreshing) return;
    setState(() {
      _selectedIndex = index;
      _wrongTapped   = index != _correctIndex;
    });

    if (index != _correctIndex) {
      setState(() => _refreshing = true);

      final result = await WhatsAppService.reportWrongOtp(
        phone:     widget.car.guestPhone,
        carNumber: widget.car.vehicleNumber,
      );

      if (!mounted) return;

      if (result != null && result['success'] == true) {
        final newOtp     = result['otp']?.toString() ?? '';
        final newOptions = result['options'];
        if (newOtp.isNotEmpty &&
            newOptions is List &&
            newOptions.length == 3) {
          setState(() {
            _otpOptions   = newOptions.map((e) => e.toString()).toList();
            _correctIndex = _otpOptions.indexOf(newOtp);
            if (_correctIndex == -1) _correctIndex = 0;
            _selectedIndex = null;
            _wrongTapped   = false;
            _refreshing    = false;
          });
          return;
        }
      }

      // Server call failed — generate new circles locally, never navigate back
      final rng     = Random();
      final localOtp = (10 + rng.nextInt(90)).toString();
      final fakes    = <String>[];
      while (fakes.length < 2) {
        final fake = (10 + rng.nextInt(90)).toString();
        if (fake != localOtp && !fakes.contains(fake)) fakes.add(fake);
      }
      final newOptions = [localOtp, fakes[0], fakes[1]]..shuffle(rng);
      setState(() {
        _otpOptions    = newOptions;
        _correctIndex  = newOptions.indexOf(localOtp);
        _selectedIndex = null;
        _wrongTapped   = false;
        _refreshing    = false;
      });
    }
  }

  Future<void> _onDeliver() async {
    if (!_deliverReady) return;
    setState(() => _delivering = true);

    // v2, v3, v4 are picked randomly by server — send empty strings
    final success = await WhatsAppService.verifyOtpAndDeliver(
      phone:  widget.car.guestPhone,
      otp:    _otpOptions[_correctIndex],
      docId:  widget.car.id,
      v2:     '',
      v3:     '',
      v4:     '',
    );

    if (!success) {
      await ApiService().updateStatus(widget.car.id, 'delivered');
    }

    setState(() => _delivering = false);
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => HandoverSuccessScreen(
          vehicleNumber: widget.car.vehicleNumber,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: Column(
          children: [

            // Cancel handover
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.arrow_back,
                        color: Colors.white, size: 14),
                    const SizedBox(width: 4),
                    Text('Cancel Handover',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white, fontSize: 10)),
                  ]),
                ),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 8),

                    Text('Handover Car',
                        style: GoogleFonts.instrumentSans(
                            color:      Colors.white,
                            fontSize:   20,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 16),

                    WotikoPlate(
                        number:  widget.car.vehicleNumber,
                        height:  40,
                        numSize: 14),
                    const SizedBox(height: 28),

                    // Status text
                    _refreshing
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 12, height: 12,
                                child: CircularProgressIndicator(
                                    color: Colors.orange,
                                    strokeWidth: 1.5),
                              ),
                              const SizedBox(width: 8),
                              Text('Sending new code to guest...',
                                  style: GoogleFonts.instrumentSans(
                                      color:    Colors.orange,
                                      fontSize: 14)),
                            ],
                          )
                        : Text(
                            _wrongTapped
                                ? 'Wrong code — new code sent to guest'
                                : 'Guest will share code',
                            style: GoogleFonts.instrumentSans(
                              color: _wrongTapped
                                  ? Colors.orange : Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                    const SizedBox(height: 24),

                    // 3 OTP circles
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (i) {
                        final isSelected = _selectedIndex == i;
                        final isWrong    = isSelected && i != _correctIndex;
                        final isRight    = isSelected && i == _correctIndex;
                        return GestureDetector(
                          onTap: () => _onCircleTap(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            width: 80, height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isRight
                                    ? const Color(0xFF10BE81)
                                    : isWrong
                                        ? Colors.red
                                        : Colors.white30,
                                width: isSelected ? 2.5 : 1.5,
                              ),
                              color: isRight
                                  ? const Color(0xFF10BE81).withOpacity(0.12)
                                  : isWrong
                                      ? Colors.red.withOpacity(0.10)
                                      : Colors.transparent,
                            ),
                            child: Center(
                              child: Text(_otpOptions[i],
                                  style: GoogleFonts.instrumentSans(
                                    color: isRight
                                        ? const Color(0xFF10BE81)
                                        : isWrong
                                            ? Colors.red
                                            : Colors.white,
                                    fontSize:   26,
                                    fontWeight: FontWeight.w700,
                                  )),
                            ),
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),

            // Deliver button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: WotikoButton(
                label:   'Deliver',
                loading: _delivering,
                onTap:   _deliverReady ? _onDeliver : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// HANDOVER SUCCESS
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
            const Icon(Icons.check,
                color: Color(0xFF10BE81), size: 96),
            const SizedBox(height: 24),
            Text('Handover successful',
                style: GoogleFonts.instrumentSans(
                    color:      Colors.white,
                    fontSize:   20,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 24),
            WotikoPlate(
                number: vehicleNumber, height: 70, numSize: 24),
            const SizedBox(height: 24),
            Text('Car returned to guest',
                style: GoogleFonts.instrumentSans(
                    color:      Colors.white,
                    fontSize:   18,
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 16),
            Text('Completed at ${_completedTime()}',
                style: GoogleFonts.instrumentSans(
                    color: Colors.white54, fontSize: 14)),
            const Spacer(flex: 2),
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