import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shipvyom/data/core/color.dart';
import 'package:shipvyom/presentation/widgets/section_head.dart';
import '../widgets/track_package_card.dart';
import '../widgets/service_card.dart';
import '../widgets/order_card.dart';
import 'tracking_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch() {
    final text = _searchController.text.trim();
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.length >= 5) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TrackingScreen(tripId: "TRIP-12345")),
      );
    } else {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please enter at least 5 digits to track your package',
            style: GoogleFonts.inter(fontSize: 13),
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          backgroundColor: AppColors.textDark,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  static const List<OrderCardModel> _orders = [
    OrderCardModel(
      trackingId: 'RU 93474764',
      location: 'Gateway of India , Mumbai',
      status: OrderStatus.accepted,
      isBox: true,
    ),
    OrderCardModel(
      trackingId: 'RU 98474732',
      location: 'Marine Drive:, Mumbai',
      status: OrderStatus.pending,
      isBox: false,
    ),
    OrderCardModel(
      trackingId: 'RU 98574732',
      location: 'Rajabai Clock Tower, Mumbai',
      status: OrderStatus.pending,
      isBox: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark, // dark icons on light map
      ),
    );
    final mediaQuery = MediaQuery.of(context);
    final horizontalPad = mediaQuery.size.width * 0.05;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 18),

                    // ── Top App Bar ──
                    _AppBar(),

                    const SizedBox(height: 22),

                    // ── Track Package Card ──
                    TrackPackageCard(
                      controller: _searchController,
                      onSearch: _onSearch,
                    ),

                    const SizedBox(height: 28),

                    // ── More Services ──
                    SectionHeader(title: 'More Services'),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ),

            // Services carousel — extends edge to edge (only left padding)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(left: horizontalPad),
                child: const ServicesCarousel(),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 28),

                    // ── Order in Progress ──
                    SectionHeader(title: 'Order in Progress'),
                    const SizedBox(height: 14),

                    // Order cards
                    ..._orders.map(
                      (order) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: OrderCard(model: order),
                      ),
                    ),
                    ..._orders.map(
                      (order) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: OrderCard(model: order),
                      ),
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppBar extends StatelessWidget {
  const _AppBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Hamburger
        _IconBtn(icon: Icons.menu_rounded, onTap: () {}),

        const Spacer(),

        // Location
        const Icon(
          Icons.location_on_rounded,
          size: 18,
          color: AppColors.textDark,
        ),
        const SizedBox(width: 4),
        Text(
          'Marine Drive , Mumbai',
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
            letterSpacing: -0.2,
          ),
        ),

        const Spacer(),

        // Profile
        _IconBtn(icon: Icons.person_outline_rounded, onTap: () {}),
      ],
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _IconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Icon(icon, size: 27, color: AppColors.textDark),
    );
  }
}
