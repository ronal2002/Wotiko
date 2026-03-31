// lib/screens/home_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants.dart';
import '../models/parking_model.dart';
import 'add_car_screen.dart';
import 'all_requests_screen.dart';
import 'car_details_screen.dart';
import 'retrieve_alert_screen.dart';
import '../main.dart' show localNotif;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<ParkingModel> _retrieveRequests = [];
  StreamSubscription? _firestoreSub;
  final Set<String> _shownPopups = {};

  @override
  void initState() {
    super.initState();
    _listenRetrieveRequests();
  }

  @override
  void dispose() {
    _firestoreSub?.cancel();
    super.dispose();
  }

  void _listenRetrieveRequests() {
    _firestoreSub = FirebaseFirestore.instance
        .collection('parked_cars')
        .where('status', isEqualTo: 'retrieve_requested')
        .snapshots()
        .listen((snapshot) {
      final requests = snapshot.docs.map((doc) {
        final d = doc.data();
        return ParkingModel(
          id:            doc.id,
          driverName:    d['driver_name']    ?? '',
          guestPhone:    d['guest_phone']    ?? '',
          vehicleNumber: d['vehicle_number'] ?? '',
          parkingArea:   d['parking_area']   ?? '',
          parkingDetail: d['parking_detail'] ?? '',
          status:        d['status']         ?? '',
          otp:           d['otp']?.toString(),
        );
      }).toList();

      if (mounted) setState(() => _retrieveRequests = requests);

      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added ||
            change.type == DocumentChangeType.modified) {
          final d = change.doc.data();
          if (d == null) continue;
          if ((d['status'] ?? '') != 'retrieve_requested') continue;
          final carId   = change.doc.id;
          final vehicle = d['vehicle_number'] ?? '';
          if (!_shownPopups.contains(carId) && mounted) {
            _shownPopups.add(carId);
            localNotif.cancel(carId.hashCode);
            Navigator.push(
              context,
              PageRouteBuilder(
                opaque:             false,
                barrierColor:       Colors.transparent,
                barrierDismissible: false,
                pageBuilder: (_, __, ___) => RetrieveAlertScreen(
                  carId:         carId,
                  vehicleNumber: vehicle,
                ),
              ),
            );
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final recent  = _retrieveRequests.take(4).toList();
    final hasMore = _retrieveRequests.length > 4;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top scrollable section ───────────────────────
          Expanded(
            child: SafeArea(
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                        minHeight: constraints.maxHeight),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment:  MainAxisAlignment.start,
                      children: [
                        const SizedBox(height: 24),

                        // Greeting — top left
                        Text(
                          'Hi ${AppConstants.driverName}',
                          style: GoogleFonts.instrumentSans(
                            color:      Colors.white,
                            fontSize:   24,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppConstants.parkingLocation,
                          style: GoogleFonts.instrumentSans(
                            color:    Colors.white54,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Car requests
                        if (recent.isNotEmpty) ...[
                          Text(
                            'Car requests',
                            style: GoogleFonts.instrumentSans(
                              color:    Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...recent.map((c) => _HomeTile(
                                car:      c,
                                onAccept: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CarDetailsScreen(car: c),
                                  ),
                                ),
                              )),
                          const SizedBox(height: 8),
                          if (hasMore)
                            GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AllRequestsScreen(),
                                ),
                              ),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 12),
                                  child: Text(
                                    'View all',
                                    style: GoogleFonts.instrumentSans(
                                      color:      const Color(0xFF10BE81),
                                      fontSize:   14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Add Car — bottom green half ──────────────────
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddCarScreen()),
            ),
            child: Container(
              width:  double.infinity,
              height: MediaQuery.of(context).size.height * 0.5,
              color:  const Color(0xFF10BE81),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width:  120,
                    height: 120,
                    child: CustomPaint(painter: _CrossPainter()),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Add Car',
                    style: GoogleFonts.instrumentSans(
                      color:      Colors.black,
                      fontSize:   20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CrossPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color       = Colors.black
      ..strokeWidth = 3.5
      ..strokeCap   = StrokeCap.square;
    final cx  = size.width  / 2;
    final cy  = size.height / 2;
    final arm = size.width  * 0.32;
    canvas.drawLine(Offset(cx - arm, cy), Offset(cx + arm, cy), paint);
    canvas.drawLine(Offset(cx, cy - arm), Offset(cx, cy + arm), paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ─────────────────────────────────────────────────────────────
// Home tile
// ─────────────────────────────────────────────────────────────
class _HomeTile extends StatelessWidget {
  final ParkingModel car;
  final VoidCallback onAccept;
  const _HomeTile({required this.car, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color:  const Color(0xFF141414),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          WotikoPlate(number: car.vehicleNumber, height: 36, numSize: 14),
          const SizedBox(width: 10),
          Container(
            constraints: const BoxConstraints(minWidth: 36),
            height:  36,
            padding: car.parkingArea.length > 1
                ? const EdgeInsets.symmetric(horizontal: 10)
                : EdgeInsets.zero,
            color: const Color(0xFF1A1A1A),
            child: Center(
              child: Text(
                car.parkingArea,
                style: GoogleFonts.instrumentSans(
                  color:      Colors.white,
                  fontSize:   14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: onAccept,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 9),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white38),
              ),
              child: Text(
                'Accept',
                style: GoogleFonts.instrumentSans(
                  color:      Colors.white,
                  fontSize:   13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// SHARED WIDGETS
// ═══════════════════════════════════════════════════════════

class WotikoPlate extends StatelessWidget {
  final String number;
  final double height;
  final double numSize;

  const WotikoPlate({
    super.key,
    required this.number,
    this.height  = 56,
    this.numSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    final indW = height * 0.8;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color:  Colors.white,
        border: Border.all(color: Colors.black26, width: 1.5),
      ),
      child: IntrinsicWidth(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width:  indW,
              height: height,
              color:  const Color(0xFF003399),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.circle_outlined,
                      color: Colors.white, size: height * 0.18),
                  Text(
                    'IND',
                    style: GoogleFonts.instrumentSans(
                      color:      Colors.white,
                      fontSize:   height * 0.14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: height * 0.2),
              child: Text(
                number,
                style: GoogleFonts.instrumentSans(
                  color:         Colors.black,
                  fontSize:      numSize,
                  fontWeight:    FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WotikoButton extends StatelessWidget {
  final String       label;
  final VoidCallback? onTap;
  final bool         filled;
  final bool         loading;

  const WotikoButton({
    super.key,
    required this.label,
    required this.onTap,
    this.filled  = true,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width:  double.infinity,
        height: 52,
        decoration: BoxDecoration(
          color: filled
              ? (onTap != null
                  ? const Color(0xFF10BE81)
                  : const Color(0xFF10BE81).withOpacity(0.4))
              : Colors.transparent,
          border: filled ? null : Border.all(color: Colors.black26),
        ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width:  22,
                  height: 22,
                  child:  CircularProgressIndicator(
                    color:       Colors.black,
                    strokeWidth: 2.5,
                  ),
                )
              : Text(
                  label,
                  style: GoogleFonts.instrumentSans(
                    color: filled
                        ? const Color(0xFF070508)
                        : Colors.black,
                    fontSize:   16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }
}