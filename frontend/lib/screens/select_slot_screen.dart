// ============================================================
//  lib/screens/select_slot_screen.dart
//  Screen 3 — Choose or type parking slot
// ============================================================

import 'package:flutter/material.dart';
import '../constants.dart';
import 'done_screen.dart';

class SelectSlotScreen extends StatefulWidget {
  final String guestPhone;
  final String vehicleNumber;

  const SelectSlotScreen({
    super.key,
    required this.guestPhone,
    required this.vehicleNumber,
  });

  @override
  State<SelectSlotScreen> createState() => _SelectSlotScreenState();
}

class _SelectSlotScreenState extends State<SelectSlotScreen> {
  final _customSlotCtrl   = TextEditingController();
  final _customDetailCtrl = TextEditingController();
  bool _showCustomInput   = false;

  @override
  void dispose() {
    _customSlotCtrl.dispose();
    _customDetailCtrl.dispose();
    super.dispose();
  }

  void _goToDone(String slot, String detail) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DoneScreen(
          guestPhone:    widget.guestPhone,
          vehicleNumber: widget.vehicleNumber,
          parkingArea:   slot,
          parkingDetail: detail, countryFlag: '', countryCode: '', localPhone: '',
        ),
      ),
    );
  }

  void _submitCustom() {
    final slot   = _customSlotCtrl.text.trim();
    final detail = _customDetailCtrl.text.trim();

    if (slot.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Enter slot name'), backgroundColor: Colors.red),
      );
      return;
    }

    _goToDone(
      slot.toUpperCase(),
      detail.isEmpty ? 'Custom parking area' : detail,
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

            // Back button
            Padding(
              padding: const EdgeInsets.all(16),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.arrow_back, color: Colors.white),
              ),
            ),

            // Vehicle number plate display
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.black26, width: 2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 3),
                      color: const Color(0xFF003399),
                      child: const Text('IND',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 7,
                              fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.vehicleNumber,
                      style: const TextStyle(
                          color: Colors.black,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text('Select parking spot',
                  style: TextStyle(color: Colors.white54, fontSize: 14)),
            ),

            const SizedBox(height: 10),

            // ── Slots List ────────────────────────────────
            Expanded(
              child: ListView(
                children: [

                  // Default slots from constants
                  ...AppConstants.defaultSlots.map(
                    (s) => _SlotTile(
                      slot:   s['slot']!,
                      detail: s['detail']!,
                      onTap:  () => _goToDone(s['slot']!, s['detail']!),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // ── Custom Slot Option ─────────────────
                  GestureDetector(
                    onTap: () =>
                        setState(() => _showCustomInput = !_showCustomInput),
                    child: Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 4),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A1A1A),
                        borderRadius: BorderRadius.circular(0),
                        border: Border.all(
                            color: const Color(0xFF1DB954).withOpacity(0.5)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.add,
                            color: Color(0xFF1DB954), size: 20),
                        const SizedBox(width: 12),
                        const Text('Type custom area name',
                            style: TextStyle(
                                color: Color(0xFF1DB954), fontSize: 14)),
                        const Spacer(),
                        Icon(
                          _showCustomInput
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          color: Colors.white38,
                        ),
                      ]),
                    ),
                  ),

                  // Custom input (expandable)
                  if (_showCustomInput)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1A1A),
                          borderRadius: BorderRadius.circular(0),
                        ),
                        child: Column(children: [
                          _inputField(_customSlotCtrl,
                              'Slot name (e.g. P8)', TextCapitalization.characters),
                          const SizedBox(height: 10),
                          _inputField(_customDetailCtrl,
                              'Area description (optional)', TextCapitalization.sentences),
                          const SizedBox(height: 14),
                          GestureDetector(
                            onTap: _submitCustom,
                            child: Container(
                              width: double.infinity,
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1DB954),
                                borderRadius: BorderRadius.circular(0),
                              ),
                              child: const Center(
                                child: Text('Park Here',
                                    style: TextStyle(
                                        color: Colors.black,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inputField(TextEditingController ctrl, String hint,
      TextCapitalization cap) {
    return TextField(
      controller: ctrl,
      textCapitalization: cap,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: const Color(0xFF2A2A2A),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(0),
            borderSide: BorderSide.none),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}

// ── Slot List Tile ────────────────────────────────────────────
class _SlotTile extends StatelessWidget {
  final String slot;
  final String detail;
  final VoidCallback onTap;

  const _SlotTile({
    required this.slot,
    required this.detail,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(0),
        ),
        child: Row(children: [
          SizedBox(
            width: 36,
            child: Text(slot,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(detail,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.65), fontSize: 13)),
          ),
          const Icon(Icons.chevron_right, color: Colors.white24, size: 18),
        ]),
      ),
    );
  }
}