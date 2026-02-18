import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shipvyom/data/core/color.dart';


class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
            letterSpacing: -0.2,
          ),
        ),
        GestureDetector(
          onTap: onAction,
          child: Container(
            padding: const EdgeInsets.all(4),
            child: const Icon(
              Icons.swap_horiz_rounded,
              color: AppColors.textDark,
              size: 22,
            ),
          ),
        ),
      ],
    );
  }
}