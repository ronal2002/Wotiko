// lib/screens/splash_screen.dart
// No external packages needed — renders wotiko logo in pure Flutter
import 'dart:async';
import 'package:flutter/material.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {

  late AnimationController _fadeController;
  late AnimationController _loaderController;
  late Animation<double>   _fade;
  late Animation<double>   _scale;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fade  = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.85, end: 1.0).animate(
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOutBack));
    _fadeController.forward();

    _loaderController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    Timer(const Duration(milliseconds: 2800), () {
      if (mounted) {
        Navigator.pushReplacement(context,
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const HomeScreen(),
            transitionDuration: const Duration(milliseconds: 600),
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _loaderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Stack(
        children: [

          // ── Logo centered ────────────────────────────────
          Center(
            child: ScaleTransition(
              scale: _scale,
              child: FadeTransition(
                opacity: _fade,
                child: Image.asset(
                  'assets/splash_screen.png',
                  width: MediaQuery.of(context).size.width * 0.6,
                  fit: BoxFit.contain,
                  // If image fails to load, show wotiko text fallback
                  errorBuilder: (_, __, ___) => const _WotikoLogo(),
                ),
              ),
            ),
          ),

          // ── 3-dot animated loader at bottom ──────────────
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: _loaderController,
              builder: (_, __) =>
                  _DotLoader(progress: _loaderController.value),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Fallback wotiko logo in pure Flutter ─────────────────────
class _WotikoLogo extends StatelessWidget {
  const _WotikoLogo();

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: const TextSpan(
        style: TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.w700,
          letterSpacing: -1,
        ),
        children: [
          TextSpan(text: 'w',  style: TextStyle(color: Color(0xFF10BE81))),
          TextSpan(text: 'o',  style: TextStyle(color: Color(0xFF10BE81))),
          TextSpan(text: 't',  style: TextStyle(color: Color(0xFF10BE81))),
          TextSpan(text: 'i',  style: TextStyle(color: Color(0xFF10BE81))),
          TextSpan(text: 'k',  style: TextStyle(color: Color(0xFF10BE81))),
          TextSpan(text: 'o',  style: TextStyle(color: Color(0xFF10BE81))),
        ],
      ),
    );
  }
}

// ── 3-dot animated loader ─────────────────────────────────────
class _DotLoader extends StatelessWidget {
  final double progress;
  const _DotLoader({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        final delay   = i * 0.25;
        final t       = ((progress - delay) % 1.0 + 1.0) % 1.0;
        final opacity = (t < 0.5 ? t * 2 : (1 - t) * 2).clamp(0.15, 1.0);
        final size    = 6.0 + (opacity * 3);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Container(
            width: size, height: size,
            decoration: BoxDecoration(
              color: Color.fromRGBO(29, 185, 84, opacity),
              shape: BoxShape.circle,
            ),
          ),
        );
      }),
    );
  }
}