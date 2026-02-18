import '../models/trip_model.dart';
import '../services/api_service.dart';

class TripRepository {
  final MockApiService _apiService;

  TripRepository({MockApiService? apiService})
    : _apiService = apiService ?? MockApiService();

  Future<TripModel> fetchTripStatus(String tripId, {String? authToken}) async {
    // In a real app, pass authToken in headers: {'Authorization': 'Bearer $authToken'}
    try {
      return await _apiService.getTripStatus(tripId);
    } catch (e) {
      throw Exception("Failed to fetch trip status: $e");
    }
  }

  Future<String> fetchEta(String tripId, {String? authToken}) async {
    try {
      return await _apiService.getEta(tripId);
    } catch (e) {
      throw Exception("Failed to fetch ETA: $e");
    }
  }
}
