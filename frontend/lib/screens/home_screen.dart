// lib/screens/home_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../constants.dart';
import '../models/parking_model.dart';
import 'add_car_screen.dart';
import 'all_requests_screen.dart';
import 'car_details_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<ParkingModel> _retrieveRequests = [];
  StreamSubscription? _firestoreSub;
  final Set<String> _shownPopups = {};
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _listenRetrieveRequests();
    _saveFcmToken();
    _audioPlayer.setVolume(1.0); // full volume
  }

  // Save FCM token to Firestore so server can send push notifications
  Future<void> _saveFcmToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await FirebaseFirestore.instance
            .collection('fcm_tokens')
            .doc(token)
            .set({'token': token, 'updatedAt': FieldValue.serverTimestamp()});
        print('✅ FCM token saved');
      }
    } catch (e) {
      print('❌ FCM token error: \$e');
    }
  }

  @override
  void dispose() {
    _firestoreSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _listenRetrieveRequests() {
    _firestoreSub = FirebaseFirestore.instance
        .collection('parked_cars')
        .where('status', isEqualTo: 'retrieve_requested')
        .snapshots()
        .listen((snapshot) {
      final List<ParkingModel> requests = [];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        requests.add(ParkingModel(
          id:            doc.id,
          driverName:    data['driver_name']    ?? '',
          guestPhone:    data['guest_phone']    ?? '',
          vehicleNumber: data['vehicle_number'] ?? '',
          parkingArea:   data['parking_area']   ?? '',
          parkingDetail: data['parking_detail'] ?? '',
          status:        data['status']         ?? '',
          otp:           data['otp']?.toString(),
        ));
      }
      if (mounted) setState(() => _retrieveRequests = requests);

      for (final change in snapshot.docChanges) {
        // Listen to BOTH added AND modified
        // - added: new retrieve_requested doc created directly
        // - modified: existing parked doc status changed to retrieve_requested
        if (change.type == DocumentChangeType.added ||
            change.type == DocumentChangeType.modified) {
          final data = change.doc.data();
          if (data == null) continue;

          // Only trigger popup if status is retrieve_requested
          if ((data['status'] ?? '') != 'retrieve_requested') continue;

          final car = ParkingModel(
            id:            change.doc.id,
            driverName:    data['driver_name']    ?? '',
            guestPhone:    data['guest_phone']    ?? '',
            vehicleNumber: data['vehicle_number'] ?? '',
            parkingArea:   data['parking_area']   ?? '',
            parkingDetail: data['parking_detail'] ?? '',
            status:        data['status']         ?? '',
            otp:           data['otp']?.toString(),
          );
          if (!_shownPopups.contains(car.id) && mounted) {
            _shownPopups.add(car.id);
            _audioPlayer.play(AssetSource('car_lock_sms.mp3'));
            _showRetrievePopup(car);
          }
        }
      }
    });
  }

  Future<void> _acceptCar(ParkingModel car) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => CarDetailsScreen(car: car)));
  }

  // ── Retrieve popup — TRUE CENTER on screen ──────────────
  void _showRetrievePopup(ParkingModel car) {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'retrieve',
      barrierColor: Colors.black.withOpacity(0.65),
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (ctx, anim, _, child) => ScaleTransition(
        scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
        child: child,
      ),
      pageBuilder: (ctx, _, __) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(children: [
                  Text('Car Retrieve Request',
                      style: GoogleFonts.instrumentSans(
                          color: Colors.black,
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Image.asset('assets/splash_screen.png',
                      width: 61, height: 16, fit: BoxFit.contain),
                ]),
                const SizedBox(height: 16),

                Text('Vehicle Number',
                    style: GoogleFonts.instrumentSans(
                        color: Colors.black54, fontSize: 12)),
                const SizedBox(height: 8),

                // Full width plate
                SizedBox(
                  width: double.infinity,
                  child: WotikoPlate(
                      number: car.vehicleNumber, height: 60, numSize: 22),
                ),
                const SizedBox(height: 20),

                // Buttons — 49px height
                Row(children: [
                  Expanded(child: _PopupButton(
                    label: 'Skip',
                    onTap: () => Navigator.pop(ctx),
                    filled: false,
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: _PopupButton(
                    label: 'Accept',
                    onTap: () {
                      Navigator.pop(ctx);
                      _acceptCar(car);
                    },
                    filled: true,
                  )),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recent = _retrieveRequests.take(4).toList();
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),

                    // Hi Ken — 24px semibold
                    Text('Hi ${AppConstants.driverName}',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),

                    // Location — 14px
                    Text(AppConstants.parkingLocation,
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white54, fontSize: 14)),
                    const SizedBox(height: 28),

                    // Car requests — 14px, no badge
                    Text('Car requests',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 12),

                    if (recent.isNotEmpty) ...[
                      ...recent.map((c) => _HomeTile(
                            car: c, onAccept: () => _acceptCar(c))),
                      const SizedBox(height: 16),
                    ],

                    // View all
                    GestureDetector(
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(
                              builder: (_) => const AllRequestsScreen())),
                      child: Center(
                        child: Text('View all',
                            style: GoogleFonts.instrumentSans(
                                color: const Color(0xFF10BE81),
                                fontSize: 14)),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),

          // ── Add Car ───────────────────────────────────────
          GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AddCarScreen())),
            child: Container(
              width: double.infinity,
              height: MediaQuery.of(context).size.height * 0.5,
              color: const Color(0xFF10BE81),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Plus icon 160×160
                  Image.asset('assets/plus.png',
                      width: 160, height: 160, fit: BoxFit.contain),
                  const SizedBox(height: 8),
                  Text('Add Car',
                      style: GoogleFonts.instrumentSans(
                          color: Colors.black,
                          fontSize: 20,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Home list tile ────────────────────────────────────────────
class _HomeTile extends StatelessWidget {
  final ParkingModel car;
  final VoidCallback onAccept;
  const _HomeTile({required this.car, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF141414),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(children: [
        WotikoPlate(number: car.vehicleNumber, height: 36, numSize: 13),
        const SizedBox(width: 12),
        _WingBox(label: car.parkingArea),
        const Spacer(),
        GestureDetector(
          onTap: onAccept,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(border: Border.all(color: Colors.white38)),
            child: Text('Accept',
                style: GoogleFonts.instrumentSans(
                    color: Colors.white, fontSize: 13,
                    fontWeight: FontWeight.w500)),
          ),
        ),
      ]),
    );
  }
}

// ── Wing box ──────────────────────────────────────────────────
class _WingBox extends StatelessWidget {
  final String label;
  const _WingBox({required this.label});
  @override
  Widget build(BuildContext context) {
    final isOther = label.toUpperCase() == 'OTHER';
    return Container(
      width: isOther ? null : 36,
      height: 36,
      padding: isOther
          ? const EdgeInsets.symmetric(horizontal: 8)
          : EdgeInsets.zero,
      color: const Color(0xFF1A1A1A),
      child: Center(
        child: Text(label,
            style: GoogleFonts.instrumentSans(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500)),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// SHARED WIDGETS — used across all screens
// ═══════════════════════════════════════════════════════════

/// Popup button — 49px height, radius 0, used only in popup
class _PopupButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  const _PopupButton({required this.label, required this.onTap, required this.filled});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 49,
        decoration: BoxDecoration(
          color: filled ? const Color(0xFF10BE81) : Colors.white,
          border: filled ? null : Border.all(color: Colors.black26),
        ),
        child: Center(
          child: Text(label,
              style: GoogleFonts.instrumentSans(
                  color: filled ? Colors.black : Colors.black,
                  fontSize: 14,
                  fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

/// Indian number plate — reusable
class WotikoPlate extends StatelessWidget {
  final String number;
  final double height;
  final double numSize;
  const WotikoPlate({
    super.key,
    required this.number,
    this.height = 56,
    this.numSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    final indW = height * 0.75;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black26, width: 1.5),
      ),
      child: Row(children: [
        Container(
          width: indW, height: height,
          color: const Color(0xFF003399),
          child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.circle_outlined,
                    color: Colors.white, size: height * 0.17),
                Text('IND',
                    style: GoogleFonts.instrumentSans(
                        color: Colors.white,
                        fontSize: height * 0.13,
                        fontWeight: FontWeight.bold)),
              ]),
        ),
        SizedBox(
          width: numSize * (number.length + 1.5),
          child: Center(
            child: Text(number,
                style: GoogleFonts.instrumentSans(
                    color: Colors.black,
                    fontSize: numSize,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5)),
          ),
        ),
      ]),
    );
  }
}

/// Standard button — used on ALL screens
/// height: 82px, padding: 8px, radius: 0px, text: 16px semibold
class WotikoButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final bool loading;
  const WotikoButton({
    super.key,
    required this.label,
    required this.onTap,
    this.filled = true,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 52,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: filled
            ? BoxDecoration(
                color: onTap == null
                    ? const Color(0xFF10BE81).withOpacity(0.4)
                    : const Color(0xFF10BE81),
              )
            : BoxDecoration(
                color: Colors.transparent,
                border: Border.all(color: Colors.black26),
              ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 22, height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.black, strokeWidth: 2.5))
              : Text(label,
                  style: GoogleFonts.instrumentSans(
                      color: filled ? const Color(0xFF070508) : Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}