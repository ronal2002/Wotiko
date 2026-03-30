// lib/screens/done_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../models/parking_model.dart';
import '../services/api_service.dart';
import '../services/whatsapp_service.dart';
import 'home_screen.dart' show WotikoButton;

class DoneScreen extends StatefulWidget {
  final String guestPhone;
  final String countryFlag;
  final String countryCode;
  final String localPhone;
  final String vehicleNumber;
  final String parkingArea;
  final String parkingDetail;

  const DoneScreen({
    super.key,
    required this.guestPhone,
    required this.countryFlag,
    required this.countryCode,
    required this.localPhone,
    required this.vehicleNumber,
    required this.parkingArea,
    required this.parkingDetail,
  });

  @override
  State<DoneScreen> createState() => _DoneScreenState();
}

class _DoneScreenState extends State<DoneScreen> {
  bool _saving  = true;
  bool _success = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _saveAndNotify();
  }

  Future<void> _saveAndNotify() async {
    setState(() { _saving = true; _error = null; });

    final model = ParkingModel(
      id:            '',
      driverName:    AppConstants.driverName,
      guestPhone:    widget.guestPhone,
      vehicleNumber: widget.vehicleNumber,
      parkingArea:   widget.parkingArea,
      parkingDetail: widget.parkingDetail,
      status:        'parked',
    );

    final result = await ApiService().parkCar(model);

    if (result['success'] != true) {
      setState(() {
        _saving = false;
        _error  = result['error'] ?? 'Failed to save. Please try again.';
        _success = false;
      });
      return;
    }

    await WhatsAppService.sendParkingConfirmed(
      phone:           widget.guestPhone,
      vehicleNumber:   widget.vehicleNumber,
      parkingLocation: AppConstants.parkingLocation,
      slot:            widget.parkingDetail,
    );

    setState(() { _saving = false; _success = true; });
  }

  String _maskedPhone() {
    final local = widget.localPhone;
    if (local.length >= 4) {
      return '${widget.countryCode}${local.substring(0, 2)}XXXXXXXX';
    }
    return '${widget.countryCode}XXXXXXXXXX';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),

            if (_saving) ...[
              const CircularProgressIndicator(color: Color(0xFF10BE81)),
              const SizedBox(height: 20),
              Text('Saving...',
                  style: GoogleFonts.instrumentSans(
                      color: Colors.white54, fontSize: 15)),
            ]

            else if (_error != null) ...[
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(_error!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.instrumentSans(
                        color: Colors.red, fontSize: 14)),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: _saveAndNotify,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 14),
                  color: const Color(0xFF10BE81),
                  child: Text('Retry',
                      style: GoogleFonts.instrumentSans(
                          color: Colors.black,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ]

            else ...[

              // ── Tick mark 96×96 ───────────────────────────
              const Icon(Icons.check,
                  color: Color(0xFF10BE81), size: 96),

              const SizedBox(height: 5),

              // ── Done! — 24px regular ──────────────────────
              Text('Done!',
                  style: GoogleFonts.instrumentSans(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w400)),

              const SizedBox(height: 8),

              // ── Car parked successfully — 18px medium green ─
              Text('Car parked successfully',
                  style: GoogleFonts.instrumentSans(
                      color: const Color(0xFF10BE81),
                      fontSize: 18,
                      fontWeight: FontWeight.w500)),

              const SizedBox(height: 32),

              // ── Number plate ──────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Container(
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
                      width: 44, height: 56,
                      color: const Color(0xFF003399),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.circle_outlined,
                                color: Colors.white, size: 9),
                            const SizedBox(height: 2),
                            Text('IND',
                                style: GoogleFonts.instrumentSans(
                                    color: Colors.white,
                                    fontSize: 7,
                                    fontWeight: FontWeight.bold)),
                          ]),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(widget.vehicleNumber,
                            style: GoogleFonts.instrumentSans(
                                color: Colors.black,
                                fontSize: 32,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 4)),
                      ),
                    ),
                  ]),
                ),
              ),

              const SizedBox(height: 20),

              // ── Wing box — height 64px, text 30px medium ──
              Container(
                width: null,
                height: 64,
                constraints: const BoxConstraints(minWidth: 80),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A0A0A),
                  border: Border.all(
                      color: const Color(0xFF10BE81), width: 2),
                ),
                child: Center(
                  child: Text(widget.parkingArea,
                      style: GoogleFonts.instrumentSans(
                          color: const Color(0xFF10BE81),
                          fontSize: 30,
                          fontWeight: FontWeight.w500)),
                ),
              ),

              const SizedBox(height: 24),

              // ── Guest notified — 14px regular white ───────
              Text(
                'Guest notified on WhatsApp ${_maskedPhone()}',
                style: GoogleFonts.instrumentSans(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w400),
              ),
            ],

            const Spacer(flex: 2),

            // ── Back to Home button ───────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: WotikoButton(
                label: 'Back to Home',
                onTap: _success
                    ? () => Navigator.popUntil(context, (r) => r.isFirst)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}