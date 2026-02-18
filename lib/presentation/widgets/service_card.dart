import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shipvyom/data/core/color.dart';


class ServiceCardModel {
  final String title;
  final String subtitle;
  final Color bgColor;
  final Color accentColor;
  final IconData decorativeIcon;

  const ServiceCardModel({
    required this.title,
    required this.subtitle,
    required this.bgColor,
    required this.accentColor,
    required this.decorativeIcon,
  });
}

class ServiceCard extends StatelessWidget {
  final ServiceCardModel model;

  const ServiceCard({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = screenWidth * 0.56;

    return Container(
      width: cardWidth,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: model.bgColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        children: [
          // Decorative icon top-right (subtle)
          Positioned(
            right: -4,
            top: -4,
            child: Opacity(
              opacity: 0.12,
              child: Icon(
                model.decorativeIcon,
                size: 80,
                color: model.accentColor,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    model.title,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    model.subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textGrey,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Arrow button
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: model.accentColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: model.accentColor.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Horizontal services carousel
class ServicesCarousel extends StatelessWidget {
  const ServicesCarousel({super.key});

  static const List<ServiceCardModel> _services = [
    ServiceCardModel(
      title: 'Pick & Drop',
      subtitle: 'Safe & Secure',
      bgColor: AppColors.pickDropBg,
      accentColor: AppColors.primary,
      decorativeIcon: Icons.electric_moped_rounded,
    ),
    ServiceCardModel(
      title: 'Shipping',
      subtitle: 'Upto 200kg or above',
      bgColor: AppColors.shippingBg,
      accentColor: Color(0xFFE07070),
      decorativeIcon: Icons.local_shipping_rounded,
    ),
    ServiceCardModel(
      title: 'Express',
      subtitle: 'Same day delivery',
      bgColor: AppColors.expressBg,
      accentColor: Color(0xFF4CAF50),
      decorativeIcon: Icons.flash_on_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 158,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: _services.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) => ServiceCard(model: _services[index]),
      ),
    );
  }
}