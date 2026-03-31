// lib/screens/add_car_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../services/whatsapp_service.dart';
import '../constants.dart';
import '../models/parking_model.dart';
import 'home_screen.dart' show WotikoButton;
import 'done_screen.dart';

const Map<String, int> kSlotMinutes = {
  'A':     5,
  'B':     3,
  'C':     6,
  'D':     7,
  'E':     8,
  'OTHER': 10,
};

class _Country {
  final String flag, name, code;
  const _Country(this.flag, this.name, this.code);
}

class AddCarScreen extends StatefulWidget {
  const AddCarScreen({super.key});
  @override
  State<AddCarScreen> createState() => _AddCarScreenState();
}

class _AddCarScreenState extends State<AddCarScreen> {
  final _vehicleCtrl = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  bool    _loading     = false;
  String? _selectedWing;

  _Country _selectedCountry = const _Country('🇮🇳', 'India', '+91');

  final List<String> _wings = ['A', 'B', 'C', 'D', 'E'];

  final List<_Country> _countries = const [
    _Country('🇮🇳', 'India',        '+91'),
    _Country('🇺🇸', 'USA',          '+1'),
    _Country('🇬🇧', 'UK',           '+44'),
    _Country('🇦🇪', 'UAE',          '+971'),
    _Country('🇸🇦', 'Saudi Arabia', '+966'),
    _Country('🇸🇬', 'Singapore',    '+65'),
    _Country('🇦🇺', 'Australia',    '+61'),
    _Country('🇨🇦', 'Canada',       '+1'),
    _Country('🇩🇪', 'Germany',      '+49'),
    _Country('🇫🇷', 'France',       '+33'),
    _Country('🇯🇵', 'Japan',        '+81'),
    _Country('🇨🇳', 'China',        '+86'),
    _Country('🇧🇩', 'Bangladesh',   '+880'),
    _Country('🇵🇰', 'Pakistan',     '+92'),
    _Country('🇱🇰', 'Sri Lanka',    '+94'),
    _Country('🇳🇵', 'Nepal',        '+977'),
    _Country('🇲🇾', 'Malaysia',     '+60'),
    _Country('🇳🇿', 'New Zealand',  '+64'),
    _Country('🇿🇦', 'South Africa', '+27'),
    _Country('🇧🇷', 'Brazil',       '+55'),
  ];

  @override
  void dispose() {
    _vehicleCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  String get _fullPhone {
    final digits = _phoneCtrl.text.trim();
    final code   = _selectedCountry.code.replaceAll('+', '');
    if (digits.length > 10) return digits;
    return '$code$digits';
  }

  String _maskedPhone() {
    final local = _phoneCtrl.text.trim();
    if (local.length >= 4) {
      return '${_selectedCountry.code} ***** **${local.substring(local.length - 3)}';
    }
    return '${_selectedCountry.code} **********';
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:         Text(msg, style: GoogleFonts.instrumentSans()),
      backgroundColor: Colors.red.shade700,
      behavior:        SnackBarBehavior.floating,
    ));
  }

  bool _validate() {
    final vehicle = _vehicleCtrl.text.trim();
    final phone   = _phoneCtrl.text.trim();

    if (vehicle.isEmpty) { _showError('Please enter vehicle number'); return false; }
    if (vehicle.length != 4) { _showError('Vehicle number must be 4 digits'); return false; }
    if (phone.isEmpty) { _showError('Please enter guest mobile number'); return false; }
    if (_selectedCountry.code == '+91') {
      if (phone.length != 10) { _showError('Mobile number must be 10 digits'); return false; }
      if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
        _showError('Enter a valid Indian mobile number'); return false;
      }
    } else {
      if (phone.length < 5) { _showError('Enter a valid mobile number'); return false; }
    }
    if (_selectedWing == null) { _showError('Please select a parking wing'); return false; }
    return true;
  }

  Future<void> _onAddCar() async {
    if (!_validate()) return;
    setState(() => _loading = true);

    final vehicle    = _vehicleCtrl.text.trim();
    final wing       = _selectedWing!;
    final slotMins   = kSlotMinutes[wing.toUpperCase()] ?? 10;
    final parkDetail = wing == 'OTHER' ? 'Other parking area' : 'Wing $wing';

    // Check duplicate
    final hasActive = await ApiService().hasActiveCarForPhone(_fullPhone);
    if (hasActive) {
      setState(() => _loading = false);
      if (!mounted) return;
      _showError('This number already has a car parked. Deliver it first.');
      return;
    }

    // Save to Firestore
    final result = await ApiService().parkCar(ParkingModel(
      id:            '',
      driverName:    AppConstants.driverName,
      guestPhone:    _fullPhone,
      vehicleNumber: vehicle,
      parkingArea:   wing,
      parkingDetail: parkDetail,
      status:        'parked',
    ));

    if (result['success'] != true) {
      setState(() => _loading = false);
      if (!mounted) return;
      _showError(result['error'] ?? 'Failed to save. Try again.');
      return;
    }

    // MSG 1: parked template
    await WhatsAppService.sendParked(
      phone:      _fullPhone,
      carNumber:  vehicle,
      driverName: AppConstants.driverName,
      slotMins:   slotMins,
    );

    setState(() => _loading = false);
    if (!mounted) return;

    // Navigate to Done Screen
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => DoneScreen(
          guestPhone:    _fullPhone,
          countryFlag:   _selectedCountry.flag,
          countryCode:   _selectedCountry.code,
          localPhone:    _phoneCtrl.text.trim(),
          vehicleNumber: vehicle,
          parkingArea:   wing,
          parkingDetail: parkDetail,
        ),
      ),
    );
  }

  void _showCountryPicker() {
    showModalBottomSheet(
      context:         context,
      backgroundColor: const Color(0xFF141414),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Column(children: [
        const SizedBox(height: 12),
        Container(
          width: 40, height: 4,
          decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(height: 16),
        Text('Select Country Code',
            style: GoogleFonts.instrumentSans(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: _countries.length,
            itemBuilder: (_, i) {
              final c          = _countries[i];
              final isSelected = c.code == _selectedCountry.code &&
                  c.name == _selectedCountry.name;
              return ListTile(
                leading:  Text(c.flag, style: const TextStyle(fontSize: 24)),
                title:    Text(c.name,
                    style: GoogleFonts.instrumentSans(
                        color: Colors.white, fontSize: 15)),
                trailing: Text(c.code,
                    style: GoogleFonts.instrumentSans(
                        color: isSelected
                            ? const Color(0xFF10BE81) : Colors.white54,
                        fontSize: 15,
                        fontWeight: isSelected
                            ? FontWeight.w600 : FontWeight.normal)),
                tileColor: isSelected
                    ? const Color(0xFF10BE81).withOpacity(0.08) : null,
                onTap: () {
                  setState(() => _selectedCountry = c);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:          const Color(0xFF0A0A0A),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Padding(
              padding: const EdgeInsets.all(16),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.arrow_back,
                    color: Colors.white, size: 22),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),

                    Text('Vehicle number',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white, fontSize: 14)),
                    const SizedBox(height: 12),

                    Container(
                      height: 72,
                      decoration: BoxDecoration(
                        color:  Colors.white,
                        border: Border.all(color: Colors.black26, width: 2),
                      ),
                      child: Row(children: [
                        Container(
                          width: 56, height: 72,
                          color: const Color(0xFF003399),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.circle_outlined,
                                  color: Colors.white, size: 12),
                              const SizedBox(height: 2),
                              Text('IND',
                                  style: GoogleFonts.instrumentSans(
                                      color:      Colors.white,
                                      fontSize:   9,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: TextField(
                            controller:      _vehicleCtrl,
                            keyboardType:    TextInputType.number,
                            cursorColor:     const Color(0xFF10BE81),
                            maxLength:       4,
                            autofocus:       true,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly],
                            style: GoogleFonts.instrumentSans(
                                color:         Colors.black,
                                fontSize:      34,
                                fontWeight:    FontWeight.w700,
                                letterSpacing: 4),
                            decoration: InputDecoration(
                              border:         InputBorder.none,
                              counterText:    '',
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12),
                              hintText:  '0000',
                              hintStyle: GoogleFonts.instrumentSans(
                                  color: Colors.black26, fontSize: 30),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 28),

                    Text('Guest mobile number',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white, fontSize: 14)),
                    const SizedBox(height: 14),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: _showCountryPicker,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              color:  const Color(0xFF1A1A1A),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_selectedCountry.flag,
                                      style: const TextStyle(fontSize: 20)),
                                  const SizedBox(width: 6),
                                  Text(_selectedCountry.code,
                                      style: GoogleFonts.instrumentSans(
                                          color:    Colors.white,
                                          fontSize: 16)),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.keyboard_arrow_down,
                                      color: Colors.white54, size: 18),
                                ]),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller:   _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            maxLength:    15,
                            cursorColor:  const Color(0xFF10BE81),
                            style: GoogleFonts.instrumentSans(
                                color:      Colors.white,
                                fontSize:   24,
                                fontWeight: FontWeight.w400),
                            decoration: InputDecoration(
                              border:      InputBorder.none,
                              counterText: '',
                              hintText:    'Number',
                              hintStyle:   GoogleFonts.instrumentSans(
                                  color: Colors.white12, fontSize: 24),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _phoneCtrl.clear(),
                          child: const Icon(Icons.edit,
                              color: Colors.white38, size: 18),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white12, height: 1),
                    const SizedBox(height: 28),

                    Text('Select parking wing',
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white, fontSize: 14)),
                    const SizedBox(height: 12),

                    Row(
                      children: _wings.map((w) => Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                              right: w == _wings.last ? 0 : 8),
                          child: _WingTile(
                            label:    w,
                            selected: _selectedWing == w,
                            onTap:    () =>
                                setState(() => _selectedWing = w),
                          ),
                        ),
                      )).toList(),
                    ),
                    const SizedBox(height: 8),

                    _WingTile(
                      label:     'Other',
                      selected:  _selectedWing == 'OTHER',
                      onTap:     () =>
                          setState(() => _selectedWing = 'OTHER'),
                      fullWidth: true,
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: WotikoButton(
                label:   'Add Car',
                loading: _loading,
                onTap:   _loading ? null : _onAddCar,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WingTile extends StatelessWidget {
  final String       label;
  final bool         selected;
  final VoidCallback onTap;
  final bool         fullWidth;

  const _WingTile({
    required this.label,
    required this.selected,
    required this.onTap,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color:  const Color(0xFF0A0A0A),
          border: Border.all(
            color: selected
                ? const Color(0xFF10BE81) : Colors.white24,
            width: selected ? 2 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.instrumentSans(
              color:      selected
                  ? const Color(0xFF10BE81) : Colors.white,
              fontSize:   label == 'Other' ? 18 : 22,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}