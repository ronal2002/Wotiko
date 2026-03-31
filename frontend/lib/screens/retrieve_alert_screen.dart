// lib/screens/retrieve_alert_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/parking_model.dart';
import 'car_details_screen.dart';
import 'home_screen.dart' show WotikoPlate;

class RetrieveAlertScreen extends StatefulWidget {
  final String carId;
  final String vehicleNumber;

  const RetrieveAlertScreen({
    super.key,
    required this.carId,
    required this.vehicleNumber,
  });

  @override
  State<RetrieveAlertScreen> createState() => _RetrieveAlertScreenState();
}

class _RetrieveAlertScreenState extends State<RetrieveAlertScreen>
    with SingleTickerProviderStateMixin {

  final AudioPlayer _audio    = AudioPlayer();
  Timer?            _soundTimer;
  ParkingModel?     _car;
  bool              _loading      = true;
  bool              _soundStopped = false; // ensures stop() is called exactly once
  bool              _dismissed    = false; // prevents double-pop

  late AnimationController _animCtrl;
  late Animation<Offset>   _slideAnim;

  // ─────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();

    // Slide card in from top
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, -1),
      end:   Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animCtrl,
      curve:  Curves.easeOutCubic,
    ));
    _animCtrl.forward();

    _playSoundLoop();
    _loadCar();
  }

  // ─────────────────────────────────────────────────────────
  @override
  void dispose() {
    _animCtrl.dispose();
    _soundTimer?.cancel();
    // Synchronously release audio — safe even if _stopSound already ran
    _audio.stop();
    _audio.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────
  Future<void> _loadCar() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('parked_cars')
          .doc(widget.carId)
          .get();
      if (!mounted) return;
      if (doc.exists) {
        final d = doc.data()!;
        setState(() {
          _car = ParkingModel(
            id:            doc.id,
            driverName:    d['driver_name']    ?? '',
            guestPhone:    d['guest_phone']    ?? '',
            vehicleNumber: d['vehicle_number'] ?? widget.vehicleNumber,
            parkingArea:   d['parking_area']   ?? '',
            parkingDetail: d['parking_detail'] ?? '',
            status:        d['status']         ?? '',
            otp:           d['otp']?.toString(),
          );
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ─────────────────────────────────────────────────────────
  Future<void> _playSoundLoop() async {
    try {
      await _audio.setVolume(1.0);
      await _audio.setReleaseMode(ReleaseMode.loop);
      await _audio.play(AssetSource('Retrival Ringtone Wotiko.mp3'));
      // Auto-stop after 20 s if driver doesn't interact
      _soundTimer = Timer(const Duration(seconds: 20), _stopSound);
    } catch (e) {
      debugPrint('Audio play error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────
  // KEY FIX — stop sound exactly once, immediately on tap.
  //
  // Order matters:
  //   1. Cancel the 20-s auto-stop timer
  //   2. setReleaseMode(release) — disables the loop BEFORE stop()
  //      so the engine cannot restart playback after stop returns
  //   3. stop() — halts current playback
  //
  // The _soundStopped guard means it is safe to call this from
  // Skip, Accept, the timer callback, AND dispose — only the
  // first call does anything.
  // ─────────────────────────────────────────────────────────
  Future<void> _stopSound() async {
    if (_soundStopped) return;
    _soundStopped = true;
    _soundTimer?.cancel();
    _soundTimer = null;
    try {
      await _audio.setReleaseMode(ReleaseMode.release); // loop OFF first
      await _audio.stop();
    } catch (e) {
      debugPrint('Audio stop error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────
  Future<void> _onSkip() async {
    if (_dismissed) return;
    _dismissed = true;
    await _stopSound();           // sound stops instantly
    if (!mounted) return;
    await _animCtrl.reverse();    // card slides back up
    if (mounted) Navigator.pop(context);
  }

  Future<void> _onAccept() async {
    if (_dismissed) return;
    _dismissed = true;
    await _stopSound();           // sound stops instantly
    if (!mounted) return;
    await _animCtrl.reverse();    // card slides back up
    if (!mounted) return;
    Navigator.pop(context);
    if (_car != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CarDetailsScreen(car: _car!)),
      );
    }
  }

  // ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final statusBarH = MediaQuery.of(context).padding.top;

    // IMPORTANT: use Material(color: transparent) NOT Scaffold.
    // This screen is pushed with opaque:false from home_screen so
    // the home UI stays visible behind the card.
    // Scaffold always paints its own background, blocking the overlay.
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // ── Transparent full-screen tap-blocker (optional) ──
          // Remove this GestureDetector if you want taps to pass through
          // to the home screen behind the card.
          Positioned.fill(
            child: GestureDetector(
              onTap: () {}, // absorb taps on the empty area
              behavior: HitTestBehavior.translucent,
            ),
          ),

          // ── Card — always at the TOP of the screen ──────────
          Positioned(
            top:   statusBarH + 8, // just below status bar
            left:  12,
            right: 12,
            child: SlideTransition(
              position: _slideAnim,
              child: _buildCard(),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  Widget _buildCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(0.18),
            blurRadius: 20,
            offset:     const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize:     MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          // ── Header row ───────────────────────────────────
          Row(children: [
            Text(
              'Car Retrieve Request',
              style: GoogleFonts.instrumentSans(
                color:      Colors.black,
                fontSize:   16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Image.asset(
              'assets/splash_screen.png',
              width: 61, height: 16,
              fit: BoxFit.contain,
            ),
          ]),
          const SizedBox(height: 12),

          // ── Label ────────────────────────────────────────
          Text(
            'Vehicle Number',
            style: GoogleFonts.instrumentSans(
              color: Colors.black54, fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),

          // ── Number plate ─────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: WotikoPlate(
              number:  _car?.vehicleNumber ?? widget.vehicleNumber,
              height:  56,
              numSize: 20,
            ),
          ),
          const SizedBox(height: 16),

          // ── Skip / Accept buttons ─────────────────────────
          Row(children: [

            // Skip
            Expanded(
              child: GestureDetector(
                onTap: _onSkip,
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color:  Colors.white,
                    border: Border.all(color: Colors.black26),
                  ),
                  child: Center(
                    child: Text(
                      'Skip',
                      style: GoogleFonts.instrumentSans(
                        color:      Colors.black,
                        fontSize:   14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 12),

            // Accept
            Expanded(
              child: GestureDetector(
                onTap: _loading ? null : _onAccept,
                child: Container(
                  height: 46,
                  color: const Color(0xFF10BE81),
                  child: Center(
                    child: _loading
                        ? const SizedBox(
                            width:  18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color:       Colors.black,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            'Accept',
                            style: GoogleFonts.instrumentSans(
                              color:      Colors.black,
                              fontSize:   14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ),
            ),

          ]),
        ],
      ),
    );
  }
}