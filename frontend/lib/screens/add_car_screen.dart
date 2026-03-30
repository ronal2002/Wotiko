// lib/screens/add_car_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/whatsapp_service.dart';
import '../services/api_service.dart';
import 'done_screen.dart';
import 'home_screen.dart' show WotikoButton, WotikoPlate;

class _Country {
  final String flag;
  final String name;
  final String code;
  const _Country(this.flag, this.name, this.code);
}

class AddCarScreen extends StatefulWidget {
  const AddCarScreen({super.key});
  @override
  State<AddCarScreen> createState() => _AddCarScreenState();
}

class _AddCarScreenState extends State<AddCarScreen> {
  final _phoneCtrl   = TextEditingController();
  final _vehicleCtrl = TextEditingController();
  bool   _showStep2     = false;
  bool   _sending       = false;
  bool   _checkingPhone = false;
  String? _selectedWing;
  final List<String> _wings = ['A', 'B', 'C', 'D', 'E'];

  _Country _selectedCountry = const _Country('🇮🇳', 'India', '+91');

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
    _phoneCtrl.dispose();
    _vehicleCtrl.dispose();
    super.dispose();
  }

  void _showCountryPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF141414),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Column(children: [
        const SizedBox(height: 12),
        Container(width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.white24,
                borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        Text('Select Country Code',
            style: GoogleFonts.instrumentSans(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: _countries.length,
            itemBuilder: (_, i) {
              final c = _countries[i];
              final isSelected = c.code == _selectedCountry.code &&
                  c.name == _selectedCountry.name;
              return ListTile(
                leading: Text(c.flag, style: const TextStyle(fontSize: 24)),
                title: Text(c.name,
                    style: GoogleFonts.instrumentSans(
                        color: Colors.white, fontSize: 15)),
                trailing: Text(c.code,
                    style: GoogleFonts.instrumentSans(
                      color: isSelected
                          ? const Color(0xFF10BE81) : Colors.white54,
                      fontSize: 15,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    )),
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

  bool _validatePhone() {
    final phone = _phoneCtrl.text.trim();
    if (phone.isEmpty) { _showError('Please enter guest mobile number'); return false; }
    if (_selectedCountry.code == '+91') {
      if (phone.length != 10) { _showError('Mobile number must be 10 digits'); return false; }
      if (!RegExp(r'^[6-9]\d{9}$').hasMatch(phone)) {
        _showError('Enter a valid Indian mobile number'); return false;
      }
    } else {
      if (phone.length < 5) { _showError('Enter a valid mobile number'); return false; }
    }
    return true;
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.instrumentSans()),
      backgroundColor: Colors.red.shade700,
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> _onNext() async {
    if (!_validatePhone()) return;
    setState(() => _checkingPhone = true);

    final phoneToCheck = _selectedCountry.code == '+91'
        ? _phoneCtrl.text.trim()
        : '${_selectedCountry.code.replaceAll('+', '')}${_phoneCtrl.text.trim()}';

    final hasActive = await ApiService().hasActiveCarForPhone(phoneToCheck);
    if (hasActive) {
      setState(() => _checkingPhone = false);
      if (!mounted) return;
      _showError('This number already has a car parked. Deliver first before adding another.');
      return;
    }

    setState(() { _checkingPhone = false; _sending = true; });
    final fullPhone =
        '${_selectedCountry.code.replaceAll('+', '')}${_phoneCtrl.text.trim()}';
    await WhatsAppService.sendVehicleReceived(fullPhone);
    setState(() { _sending = false; _showStep2 = true; });
  }

  void _onAddCar() {
    final vehicle = _vehicleCtrl.text.trim();
    if (vehicle.isEmpty) { _showError('Please enter vehicle number'); return; }
    if (vehicle.length != 4) { _showError('Enter exactly 4 digits'); return; }
    if (_selectedWing == null) { _showError('Please select a parking wing'); return; }
    final fullPhone =
        '${_selectedCountry.code.replaceAll('+', '')}${_phoneCtrl.text.trim()}';
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => DoneScreen(
        guestPhone:    fullPhone,
        countryFlag:   _selectedCountry.flag,
        countryCode:   _selectedCountry.code,
        localPhone:    _phoneCtrl.text.trim(),
        vehicleNumber: vehicle,
        parkingArea:   _selectedWing!,
        parkingDetail: _selectedWing == 'Other'
            ? 'Other parking area' : 'Wing $_selectedWing',
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      resizeToAvoidBottomInset: true,
      body: SafeArea(child: _showStep2 ? _buildStep2() : _buildStep1()),
    );
  }

  // ── STEP 1: Phone ─────────────────────────────────────────
  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),

                // Label — 14px
                Text('Guest mobile number',
                    style: GoogleFonts.instrumentSans(
                        color: Colors.white, fontSize: 14)),
                const SizedBox(height: 16),

                // Phone row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Country picker
                    GestureDetector(
                      onTap: _showCountryPicker,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1A1A),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text(_selectedCountry.flag,
                              style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 6),
                          Text(_selectedCountry.code,
                              style: GoogleFonts.instrumentSans(
                                  color: Colors.white, fontSize: 16)),
                          const SizedBox(width: 4),
                          const Icon(Icons.keyboard_arrow_down,
                              color: Colors.white54, size: 18),
                        ]),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Phone number — 44px
                    Expanded(
                      child: TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        maxLength: 15,
                        autofocus: true,
                        cursorColor: const Color(0xFF10BE81),
                        style: GoogleFonts.instrumentSans(
                            color: Colors.white,
                            fontSize: 36,
                            fontWeight: FontWeight.w300),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          counterText: '',
                          hintText: 'Number',
                          hintStyle: GoogleFonts.instrumentSans(
                              color: Colors.white12, fontSize: 36),
                        ),
                      ),
                    ),

                    // Pencil icon — 16×16
                    GestureDetector(
                      onTap: () => _phoneCtrl.clear(),
                      child: Image.asset(
                        'assets/pencil.png',
                        width: 16, height: 16,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const Divider(color: Colors.white12, height: 1),
              ],
            ),
          ),
        ),

        // Next button
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: WotikoButton(
            label: 'Next',
            loading: _sending || _checkingPhone,
            onTap: (_sending || _checkingPhone) ? null : _onNext,
          ),
        ),
      ],
    );
  }

  // ── STEP 2: Vehicle + Wing ────────────────────────────────
  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: GestureDetector(
            onTap: () => setState(() => _showStep2 = false),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Phone summary — 14px label, 22px number
                Text('Guest mobile number',
                    style: GoogleFonts.instrumentSans(
                        color: Colors.white54, fontSize: 14)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '${_selectedCountry.code} ${_phoneCtrl.text.trim()}',
                      style: GoogleFonts.instrumentSans(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: () => setState(() => _showStep2 = false),
                      child: Image.asset('assets/pencil.png',
                          width: 16, height: 16, color: Colors.white38),
                    ),
                  ],
                ),
                const Divider(color: Colors.white12, height: 24),
                const SizedBox(height: 8),

                // Vehicle number — 14px label
                Text('Vehicle number',
                    style: GoogleFonts.instrumentSans(
                        color: Colors.white54, fontSize: 14)),
                const SizedBox(height: 12),

                // Plate input — height 76px
                Container(
                  height: 76,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.black26, width: 2),
                  ),
                  child: Row(children: [
                    Container(
                      width: 58, height: 76,
                      color: const Color(0xFF003399),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.circle_outlined,
                                color: Colors.white, size: 12),
                            const SizedBox(height: 2),
                            Text('IND',
                                style: GoogleFonts.instrumentSans(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold)),
                          ]),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _vehicleCtrl,
                        keyboardType: TextInputType.number,
                        cursorColor: const Color(0xFF10BE81),
                        maxLength: 4,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        style: GoogleFonts.instrumentSans(
                            color: Colors.black,
                            fontSize: 37,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 4),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          counterText: '',
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          hintText: '0000',
                          hintStyle: GoogleFonts.instrumentSans(
                              color: Colors.black26, fontSize: 32),
                        ),
                      ),
                    ),
                  ]),
                ),

                const SizedBox(height: 28),

                // Wing selector — 14px label
                Text('Select parking wing',
                    style: GoogleFonts.instrumentSans(
                        color: Colors.white54, fontSize: 14)),
                const SizedBox(height: 12),

                // Wing grid — button text 30px
                GridView.count(
                  crossAxisCount: 5,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  children: _wings.map((w) => _WingTile(
                    label: w, selected: _selectedWing == w,
                    onTap: () => setState(() => _selectedWing = w),
                  )).toList(),
                ),
                const SizedBox(height: 8),

                // Other
                _WingTile(
                  label: 'Other',
                  selected: _selectedWing == 'Other',
                  onTap: () => setState(() => _selectedWing = 'Other'),
                  fullWidth: true,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),

        // Add Car button
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: WotikoButton(
            label: 'Add Car',
            onTap: _onAddCar,
          ),
        ),
      ],
    );
  }
}

class _WingTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool fullWidth;
  const _WingTile({
    required this.label, required this.selected,
    required this.onTap, this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: fullWidth ? 60 : null,
        decoration: BoxDecoration(
          color: const Color(0xFF0A0A0A),
          border: Border.all(
            color: selected ? const Color(0xFF10BE81) : Colors.white24,
            width: selected ? 2 : 1,
          ),
        ),
        child: Center(
          child: Text(label,
              style: GoogleFonts.instrumentSans(
                  color: selected
                      ? const Color(0xFF10BE81) : Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w500)),
        ),
      ),
    );
  }
}