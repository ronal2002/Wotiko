// lib/screens/done_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
  // Save + MSG1 are done in add_car_screen — just show success
  bool _saving  = false;
  bool _success = true;
  String? _error;

  Future<void> _saveAndNotify() async {
    // no-op — kept so the widget compiles
  }

  String _maskedPhone() {
    final local = widget.localPhone;
    if (local.length >= 4) {
      return '${widget.countryCode} ***** **${local.substring(local.length - 3)}';
    }
    return '${widget.countryCode} **********';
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
                          color:      Colors.black,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ]

            else ...[

              // Tick
              const Icon(Icons.check,
                  color: Color(0xFF10BE81), size: 80),
              const SizedBox(height: 8),

              Text('Done!',
                  style: GoogleFonts.instrumentSans(
                      color:      Colors.white,
                      fontSize:   24,
                      fontWeight: FontWeight.w400)),
              const SizedBox(height: 6),

              Text('Car parked successfully',
                  style: GoogleFonts.instrumentSans(
                      color:      const Color(0xFF10BE81),
                      fontSize:   16,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: 28),

              // Plate + Wing row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [

                    Container(
                      height: 64,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top:    BorderSide(color: Colors.black26, width: 2),
                          bottom: BorderSide(color: Colors.black26, width: 2),
                          left:   BorderSide(color: Colors.black26, width: 2),
                          right:  BorderSide(color: Colors.black26, width: 2),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 52, height: 64,
                            color: const Color(0xFF003399),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.circle_outlined,
                                    color: Colors.white, size: 10),
                                const SizedBox(height: 2),
                                Text('IND',
                                    style: GoogleFonts.instrumentSans(
                                        color:      Colors.white,
                                        fontSize:   9,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(widget.vehicleNumber,
                                style: GoogleFonts.instrumentSans(
                                    color:         Colors.black,
                                    fontSize:      28,
                                    fontWeight:    FontWeight.w700,
                                    letterSpacing: 4)),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 10),

                    Container(
                      height: 64,
                      constraints: const BoxConstraints(minWidth: 64),
                      padding: widget.parkingArea.length > 1
                          ? const EdgeInsets.symmetric(horizontal: 14)
                          : EdgeInsets.zero,
                      decoration: BoxDecoration(
                        color:  const Color(0xFF0A0A0A),
                        border: Border.all(
                            color: const Color(0xFF10BE81), width: 2),
                      ),
                      child: Center(
                        child: Text(widget.parkingArea,
                            style: GoogleFonts.instrumentSans(
                                color:      const Color(0xFF10BE81),
                                fontSize:   24,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Text(
                'Guest notified on WhatsApp ${_maskedPhone()}',
                style: GoogleFonts.instrumentSans(
                    color: Colors.white, fontSize: 13),
              ),
            ],

            const Spacer(flex: 2),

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