import 'dart:async';
import '../models/trip_model.dart';
import '../models/location_model.dart';

class MockApiService {
  // Simulate a path (Bangalore coordinates)
  final List<LocationModel> _path = [
    LocationModel(latitude: 12.9716, longitude: 77.5946), // Start
    LocationModel(latitude: 12.9650, longitude: 77.6000),
    LocationModel(latitude: 12.9580, longitude: 77.6050),
    LocationModel(latitude: 12.9500, longitude: 77.6100),
    LocationModel(latitude: 12.9420, longitude: 77.6150),
    LocationModel(latitude: 12.9352, longitude: 77.6245), // End (Destination)
  ];

  int _currentIndex = 0;
  final double _geofenceRadius = 500.0; // meters

  Future<TripModel> getTripStatus(String tripId) async {
    await Future.delayed(const Duration(milliseconds: 500)); // Network delay

    // Advance vehicle position every time this is called (simulating movement over time)
    // In a real app, this would be time-based on the server.
    // For this demo, we'll increment index if enough time passed or just increment on poll.
    // To make it smoother, we'll increment every time called, assuming 10-15s poll.
    
    if (_currentIndex < _path.length - 1) {
      _currentIndex++;
    }

    final currentLocation = _path[_currentIndex];
    final destination = _path.last;

    // Calculate distance (simple euclidean for mock, or usage of geolocator later in logic/repo)
    // Here we just return the data. Logic tells us if inside geofence.
    // Let's say last point is inside geofence.
    
    bool isInside = _currentIndex >= _path.length - 2; 

    return TripModel(
      tripId: tripId,
      status: _currentIndex == _path.length - 1 ? TripStatus.completed : TripStatus.active,
      supplyLocation: currentLocation,
      destination: destination,
      geofenceRadius: _geofenceRadius,
      eta: calculateEta(_path.length - 1 - _currentIndex),
      isInsideGeofence: isInside,
      polyline: _path,
    );
  }

  Future<String> getEta(String tripId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return calculateEta(_path.length - 1 - _currentIndex);
  }

  String calculateEta(int stepsRemaining) {
    // Assume 1 step = 2 minutes
    int minutes = stepsRemaining * 2;
    return "$minutes mins";
  }
}
