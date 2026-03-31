// lib/screens/car_details_screen.dart
//
// Driver taps Accept on home → this screen
// Driver taps Verify → calls /get-otp (NO WhatsApp message)
//   Server returns { otp, options } → OTP screen shown
// NO message sent to guest at this step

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

    // Update status to accepted
    await ApiService().updateStatus(widget.car.id, 'accepted');

    // Get OTP options from server — NO WhatsApp message sent here.
    // MSG 2 was already sent by the server when guest tapped Retrieve Car.
    // /get-otp just returns the stored OTP + 2 decoys for the circles.
    final result = await WhatsAppService.getOtpOptions(
      phone:     widget.car.guestPhone,
      carNumber: widget.car.vehicleNumber,
    );

    setState(() => _loading = false);
    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtpVerifyScreen(
          car:     widget.car,
          otpData: result,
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

                    Text('Car Details',
                        style: GoogleFonts.instrumentSans(
                            color:      Colors.white,
                            fontSize:   20,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 24),

                    // Guest phone
                    Text('Guest mobile number',
                        style: GoogleFonts.instrumentSans(
                            color:    Colors.white54,
                            fontSize: 14)),
                    const SizedBox(height: 6),
                    Text(widget.car.guestPhone,
                        style: GoogleFonts.instrumentSans(
                            color:      Colors.white,
                            fontSize:   22,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 24),

                    // Vehicle number
                    Text('Vehicle number',
                        style: GoogleFonts.instrumentSans(
                            color:    Colors.white54,
                            fontSize: 14)),
                    const SizedBox(height: 10),

                    // Large plate
                    Container(
                      width:  double.infinity,
                      height: 124,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top:    BorderSide(color: Colors.black26, width: 2),
                          bottom: BorderSide(color: Colors.black26, width: 2),
                          left:   BorderSide(color: Colors.black26, width: 2),
                          right:  BorderSide(color: Colors.black26, width: 2),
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
                                      color:      Colors.white,
                                      fontSize:   14,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(widget.car.vehicleNumber,
                                style: GoogleFonts.instrumentSans(
                                    color:         Colors.black,
                                    fontSize:      38,
                                    fontWeight:    FontWeight.w700,
                                    letterSpacing: 4)),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 28),

                    // Parked at
                    Text('Parked at',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white54, fontSize: 14)),
                    const SizedBox(height: 10),

                    Container(
                      width:  80,
                      height: 80,
                      decoration: BoxDecoration(
                        color:  const Color(0xFF1A1A1A),
                        border: Border.all(
                            color: const Color(0xFF10BE81), width: 2),
                      ),
                      child: Center(
                        child: Text(widget.car.parkingArea,
                            style: GoogleFonts.instrumentSans(
                                color:      const Color(0xFF10BE81),
                                fontSize:   28,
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
                label:   'Verify',
                loading: _loading,
                onTap:   _loading ? null : _onVerify,
              ),
            ),
          ],
        ),
      ),
    );
  }
}