import 'location_model.dart';

enum TripStatus { active, completed, cancelled }

class TripModel {
  final String tripId;
  final TripStatus status;
  final LocationModel supplyLocation;
  final LocationModel destination;
  final double geofenceRadius;
  final String eta; // human readable string or ISO duration
  final bool isInsideGeofence;
  final List<LocationModel> polyline;

  TripModel({
    required this.tripId,
    required this.status,
    required this.supplyLocation,
    required this.destination,
    required this.geofenceRadius,
    required this.eta,
    required this.isInsideGeofence,
    this.polyline = const [],
  });

  factory TripModel.fromJson(Map<String, dynamic> json) {
    return TripModel(
      tripId: json['tripId'],
      status: TripStatus.values.firstWhere(
          (e) => e.toString().split('.').last == json['status'],
          orElse: () => TripStatus.active),
      supplyLocation: LocationModel.fromJson(json['supplyLocation']),
      destination: LocationModel.fromJson(json['destination']),
      geofenceRadius: (json['geofenceRadius'] as num).toDouble(),
      eta: json['eta'],
      isInsideGeofence: json['isInsideGeofence'] ?? false,
      polyline: (json['polyline'] as List<dynamic>?)
              ?.map((e) => LocationModel.fromJson(e))
              .toList() ??
          [],
    );
  }
}
