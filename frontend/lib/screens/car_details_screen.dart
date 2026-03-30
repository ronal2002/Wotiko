// lib/screens/car_details_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/parking_model.dart';
import '../services/api_service.dart';
import '../services/whatsapp_service.dart';
import 'otp_verify_screen.dart';
import 'home_screen.dart' show WotikoButton;

class CarDetailsScreen extends StatefulWidget {
  final ParkingModel car;
  const CarDetailsScreen({super.key, required this.car});
  @override
  State<CarDetailsScreen> createState() => _CarDetailsScreenState();
}

class _CarDetailsScreenState extends State<CarDetailsScreen> {
  bool _loading = false;

  Future<void> _onVerify() async {
    setState(() => _loading = true);
    await ApiService().updateStatus(widget.car.id, 'accepted');
    final result = await WhatsAppService.sendCarReady(
      phone:     widget.car.guestPhone,
      carNumber: widget.car.vehicleNumber,
    );
    setState(() => _loading = false);
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => OtpVerifyScreen(car: widget.car, otpData: result),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Back
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.arrow_back,
                    color: Colors.white, size: 22),
              ),
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),

                    // Car Details — 20px semibold
                    Text('Car Details',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 24),

                    // Guest mobile number — 14px regular
                    Text('Guest mobile number',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white54, fontSize: 14,
                            fontWeight: FontWeight.w400)),
                    const SizedBox(height: 6),

                    // Phone — 22px semibold
                    Text(widget.car.guestPhone,
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 24),

                    // Vehicle number — 14px regular
                    Text('Vehicle number',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white54, fontSize: 14,
                            fontWeight: FontWeight.w400)),
                    const SizedBox(height: 10),

                    // Plate — height 124px, number 38px semibold, radius 0
                    Container(
                      width: double.infinity,
                      height: 124,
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
                          width: 90, height: 124,
                          color: const Color(0xFF003399),
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.circle_outlined,
                                    color: Colors.white, size: 18),
                                const SizedBox(height: 4),
                                Text('IND',
                                    style: GoogleFonts.instrumentSans(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold)),
                              ]),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(widget.car.vehicleNumber,
                                style: GoogleFonts.instrumentSans(
                                    color: Colors.black,
                                    fontSize: 38,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 4)),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 28),

                    // Parked at — 14px
                    Text('Parked at',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white54, fontSize: 14)),
                    const SizedBox(height: 10),

                    // Wing box — green border
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1A1A),
                        border: Border.all(
                            color: const Color(0xFF10BE81), width: 2),
                      ),
                      child: Center(
                        child: Text(widget.car.parkingArea,
                            style: GoogleFonts.instrumentSans(
                                color: const Color(0xFF10BE81),
                                fontSize: 28,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Verify button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: WotikoButton(
                label: 'Verify',
                loading: _loading,
                onTap: _loading ? null : _onVerify,
              ),
            ),
          ],
        ),
      ),
    );
  }
}