import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shipvyom/data/core/color.dart';

enum OrderStatus { accepted, pending, inTransit, delivered }

class OrderCardModel {
  final String trackingId;
  final String location;
  final OrderStatus status;
  final bool isBox;

  const OrderCardModel({
    required this.trackingId,
    required this.location,
    required this.status,
    required this.isBox,
  });
}

class OrderCard extends StatelessWidget {
  final OrderCardModel model;

  const OrderCard({super.key, required this.model});

  Color get _statusColor {
    switch (model.status) {
      case OrderStatus.accepted:
        return AppColors.accepted;
      case OrderStatus.pending:
        return AppColors.pending;
      case OrderStatus.inTransit:
        return AppColors.primary;
      case OrderStatus.delivered:
        return Colors.grey;
    }
  }

  String get _statusLabel {
    switch (model.status) {
      case OrderStatus.accepted:
        return 'Accepted';
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.inTransit:
        return 'In Transit';
      case OrderStatus.delivered:
        return 'Delivered';
    }
  }

  Color get _iconBg {
    if (model.isBox) return AppColors.iconGreenBg;
    return AppColors.iconOrangeBg;
  }

  Color get _iconColor {
    if (model.isBox) return AppColors.accepted;
    return AppColors.orange;
  }

  IconData get _icon {
    if (model.isBox) return Icons.inventory_2_rounded;
    return Icons.electric_moped_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon container
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: _iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(_icon, color: _iconColor, size: 26),
          ),
          const SizedBox(width: 14),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  model.trackingId,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  model.location,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
          // Status badge
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.circle,
                size: 9,
                color: _statusColor,
              ),
              const SizedBox(width: 5),
              Text(
                _statusLabel,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _statusColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}