// lib/screens/all_requests_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/parking_model.dart';
import '../services/api_service.dart';
import 'car_details_screen.dart';
import 'home_screen.dart' show WotikoPlate;

class AllRequestsScreen extends StatefulWidget {
  const AllRequestsScreen({super.key});
  @override
  State<AllRequestsScreen> createState() => _AllRequestsScreenState();
}

class _AllRequestsScreenState extends State<AllRequestsScreen> {
  final _api = ApiService();
  List<ParkingModel> _cars = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final all = await _api.getAllCars();
    final cars = all.where((c) =>
        c.status == 'parked' || c.status == 'retrieve_requested').toList();
    setState(() { _cars = cars; _loading = false; });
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
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.arrow_back,
                    color: Colors.white, size: 22),
              ),
            ),

            // Title — 20px semibold
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Text('All car requests',
                  style: GoogleFonts.instrumentSans(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 20),

            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(
                      color: Color(0xFF10BE81)))
                  : _cars.isEmpty
                      ? Center(
                          child: Text('No active requests',
                              style: GoogleFonts.instrumentSans(
                                  color: Colors.white24)))
                      : RefreshIndicator(
                          onRefresh: _load,
                          color: const Color(0xFF10BE81),
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: _cars.length,
                            separatorBuilder: (_, __) => const Divider(
                                color: Color(0xFF1E1E1E), height: 1),
                            itemBuilder: (ctx, i) =>
                                _CarRow(car: _cars[i]),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CarRow extends StatelessWidget {
  final ParkingModel car;
  const _CarRow({required this.car});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(children: [
        // Plate — mini
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.black26, width: 1.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 20, height: 30,
              color: const Color(0xFF003399),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.circle_outlined,
                        color: Colors.white, size: 6),
                    Text('IND',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white,
                            fontSize: 5,
                            fontWeight: FontWeight.bold)),
                  ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(car.vehicleNumber,
                  style: GoogleFonts.instrumentSans(
                      color: Colors.black,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ),
          ]),
        ),

        const SizedBox(width: 16),

        // Wing box
        Container(
          width: car.parkingArea.length > 1 ? null : 36,
          height: 36,
          padding: car.parkingArea.length > 1
              ? const EdgeInsets.symmetric(horizontal: 8) : EdgeInsets.zero,
          color: const Color(0xFF1A1A1A),
          child: Center(
            child: Text(car.parkingArea,
                style: GoogleFonts.instrumentSans(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500)),
          ),
        ),

        const Spacer(),

        // Accept button — green filled
        GestureDetector(
          onTap: () async {
            await Navigator.push(context,
                MaterialPageRoute(
                    builder: (_) => CarDetailsScreen(car: car)));
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 22, vertical: 10),
            color: const Color(0xFF10BE81),
            child: Text('Accept',
                style: GoogleFonts.instrumentSans(
                    color: Colors.black,
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
          ),
        ),
      ]),
    );
  }
}