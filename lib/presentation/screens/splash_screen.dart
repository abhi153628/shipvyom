// ─────────────────────────────────────────────────────────────────────────────
//  ShipVyom — Splash Screen (FIXED)
//  Dependencies (pubspec.yaml):
//    lottie: ^3.1.0
//    google_fonts: ^6.1.0
//
//  Assets (pubspec.yaml):
//    assets:
//      - assets/lottie/truck.json
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shipvyom/presentation/screens/home_page.dart';

// ── Brand Colors ──────────────────────────────────────────────────────────────
const Color kOrange = Color(0xFFF7941D);
const Color kPurple = Color(0xFF2E3192);
const Color kBackground = Color(0xFFFFFFFF);

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // ── Controllers ────────────────────────────────────────────────────────────
  late final AnimationController _truckController;
  late final AnimationController _slideController;
  late final AnimationController _textController;
  late final AnimationController _taglineController;

  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _taglineAnim;
  late final List<Animation<double>> _letterAnims;

  bool _lottieLoaded = false; // guard: sequence only starts after lottie loads

  final List<_LetterData> _letters = [
    _LetterData('S', kOrange),
    _LetterData('h', kOrange),
    _LetterData('i', kOrange),
    _LetterData('p', kOrange),
    _LetterData('V', kPurple),
    _LetterData('y', kPurple),
    _LetterData('o', kPurple),
    _LetterData('m', kPurple),
  ];

  @override
  void initState() {
    super.initState();

    // ── Truck Lottie controller
    // Duration intentionally NOT set here — set in onLoaded callback
    _truckController = AnimationController(vsync: this);

    // ── Slide controller
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(-2.0, 0), end: Offset.zero).animate(
          CurvedAnimation(parent: _slideController, curve: _TruckStopCurve()),
        );

    // ── Text controller (8 letters staggered)
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 840),
    );

    _letterAnims = List.generate(_letters.length, (i) {
      final start = i / _letters.length;
      final end = (i + 1) / _letters.length;
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _textController,
          curve: Interval(start, end, curve: Curves.easeOutBack),
        ),
      );
    });

    // ── Tagline controller
    _taglineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _taglineAnim = CurvedAnimation(
      parent: _taglineController,
      curve: Curves.easeOut,
    );
  }

  /// Called by Lottie's onLoaded — the ONLY safe place to call repeat()
  void _onLottieLoaded(LottieComposition composition) {
    if (_lottieLoaded) return; // prevent double trigger
    _lottieLoaded = true;

    // Set duration from the actual Lottie file
    _truckController.duration = composition.duration;

    // Now safe to start spinning
    _truckController.repeat();

    // Kick off full sequence
    _runSequence();
  }

  Future<void> _runSequence() async {
    await Future.delayed(const Duration(milliseconds: 120));

    // 1. Truck slides in
    await _slideController.forward();

    // 2. Truck stops — slow the wheel spin
    _truckController.stop();
    _truckController.repeat(
      period: const Duration(milliseconds: 1400), // slow idle
    );

    await Future.delayed(const Duration(milliseconds: 80));

    // 3. Letters pop in one by one
    _textController.forward();
    await Future.delayed(const Duration(milliseconds: 900));

    // 4. Tagline fades in
    _taglineController.forward();
    await Future.delayed(const Duration(milliseconds: 500));

    // 5. Navigate
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _truckController.dispose();
    _slideController.dispose();
    _textController.dispose();
    _taglineController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: kBackground,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Truck Lottie (slides in from left) ───────────────────────
            SlideTransition(
              position: _slideAnimation,
              child: SizedBox(
                width: size.width * 0.55,
                height: size.width * 0.30,
                child: Lottie.asset(
                  'asset/lottie_asset/Delivery Truck _ Loading _ Exporting (1).json',
                  controller: _truckController,
                  frameRate: FrameRate.max, // buttery on all FPS
                  onLoaded: _onLottieLoaded, // ← sequence starts here
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ── ShipVyom — letter by letter ───────────────────────────────
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(_letters.length, (i) {
                return AnimatedBuilder(
                  animation: _letterAnims[i],
                  builder: (_, __) {
                    final v = _letterAnims[i].value.clamp(0.0, 1.0);
                    return Opacity(
                      opacity: v,
                      child: Transform.translate(
                        offset: Offset(0, 14 * (1 - v)),
                        child: Text(
                          _letters[i].char,
                          style: GoogleFonts.dosis(
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                            color: _letters[i].color,
                            height: 1,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    );
                  },
                );
              }),
            ),

            const SizedBox(height: 4),

            // ── Orange accent bar (grows after letters) ───────────────────
            AnimatedBuilder(
              animation: _textController,
              builder: (_, __) {
                final v = ((_textController.value * 2) - 1).clamp(0.0, 1.0);
                return Container(
                  width: 76 * v,
                  height: 3,
                  decoration: BoxDecoration(
                    color: kOrange,
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              },
            ),

            const SizedBox(height: 10),

            // ── Tagline ───────────────────────────────────────────────────
            FadeTransition(
              opacity: _taglineAnim,
              child: Text(
                'DELIVER BEYOND',
                style: GoogleFonts.dosis(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade400,
                  letterSpacing: 4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Custom curve: fast rush → tiny overshoot → settle ────────────────────────
class _TruckStopCurve extends Curve {
  @override
  double transformInternal(double t) {
    if (t < 0.75) {
      return Curves.easeInOut.transform(t / 0.75);
    } else {
      final s = (t - 0.75) / 0.25;
      return 1.0 + 0.06 * (1 - s) * (1 - s) * (1 - s * 2);
    }
  }
}

// ── Letter model ──────────────────────────────────────────────────────────────
class _LetterData {
  final String char;
  final Color color;
  const _LetterData(this.char, this.color);
}
