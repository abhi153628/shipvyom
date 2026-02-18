import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:lottie/lottie.dart' hide Marker;
import 'package:provider/provider.dart';
import '../providers/tracking_provider.dart';
import '../../data/models/trip_model.dart';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';

// Brand color — used everywhere instead of orange
const _kBrand = Color(0xFF1E2A61);
const _kBrandLight = Color(0xFF2E3E8C); // slightly lighter for gradients

class TrackingScreen extends StatefulWidget {
  final String tripId;

  const TrackingScreen({super.key, required this.tripId});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen>
    with TickerProviderStateMixin {
  // Map controller
  final Completer<GoogleMapController> _mapControllerCompleter = Completer();
  GoogleMapController? _mapController;

  // Custom marker icons
  BitmapDescriptor? _vehicleIcon;

  // --- Smooth Marker Animation ---
  late AnimationController _markerAnimController;
  late Animation<double> _markerAnim;

  // Current animated position of the vehicle marker (updated every frame)
  LatLng _currentMarkerPos = const LatLng(0, 0);
  LatLng _markerStartPos = const LatLng(0, 0);
  LatLng _markerEndPos = const LatLng(0, 0);

  // --- Camera Animation ---
  late AnimationController _cameraAnimController;
  LatLng? _lastCameraTarget;

  // Bearing (direction vehicle is heading)
  double _currentBearing = 0.0;

  // Follow mode: camera follows vehicle
  bool _followMode = true;

  // Alert state
  bool _isAlertVisible = false;

  // Map element sets
  Set<Marker> _markers = {};
  Set<Circle> _circles = {};
  Set<Polyline> _polylines = {};

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark, // dark icons on light map
      ),
    );
    _loadCustomMarkers();

    // Marker animation: 10s easeInOut for Bezier-like natural motion
    _markerAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    _markerAnim = CurvedAnimation(
      parent: _markerAnimController,
      curve: Curves.easeInOut,
    );

    // Camera animation controller
    _cameraAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _markerAnimController.addListener(_onMarkerAnimTick);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TrackingProvider>().loadTrip(widget.tripId);
    });
  }

  @override
  void dispose() {
    _markerAnimController.removeListener(_onMarkerAnimTick);
    _markerAnimController.dispose();
    _cameraAnimController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  // Called every animation frame (~60fps)
  void _onMarkerAnimTick() {
    final t = _markerAnim.value;
    final newPos = _lerpLatLng(_markerStartPos, _markerEndPos, t);

    if (newPos.latitude != _currentMarkerPos.latitude ||
        newPos.longitude != _currentMarkerPos.longitude) {
      _currentMarkerPos = newPos;
      _rebuildMarkers();

      if (_followMode && _mapController != null) {
        _smoothFollowCamera(newPos);
      }
    }
  }

  LatLng _lerpLatLng(LatLng start, LatLng end, double t) {
    return LatLng(
      start.latitude + (end.latitude - start.latitude) * t,
      start.longitude + (end.longitude - start.longitude) * t,
    );
  }

  // Correct bearing calculation using standard radians (180)
  double _calculateBearing(LatLng start, LatLng end) {
    final lat1 = start.latitude * math.pi / 180;
    final lat2 = end.latitude * math.pi / 180;
    final dLng = (end.longitude - start.longitude) * math.pi / 180;
    final y = math.sin(dLng) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  void _smoothFollowCamera(LatLng target) {
    if (_mapController == null) return;
    final dist =
        (target.latitude - (_lastCameraTarget?.latitude ?? target.latitude))
            .abs() +
        (target.longitude - (_lastCameraTarget?.longitude ?? target.longitude))
            .abs();
    if (dist < 0.00005) return;

    _lastCameraTarget = target;
    _mapController!.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: target,
          zoom: 16.5,
          tilt: 45.0,
          bearing: _currentBearing,
        ),
      ),
    );
  }

  Future<void> _autoZoomToFitBoth(LatLng vehicle, LatLng destination) async {
    if (_mapController == null) return;
    final bounds = LatLngBounds(
      southwest: LatLng(
        math.min(vehicle.latitude, destination.latitude),
        math.min(vehicle.longitude, destination.longitude),
      ),
      northeast: LatLng(
        math.max(vehicle.latitude, destination.latitude),
        math.max(vehicle.longitude, destination.longitude),
      ),
    );
    await _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 100),
    );
  }

  void _rebuildMarkers() {
    if (!mounted) return;
    setState(() {
      _markers = {
        Marker(
          markerId: const MarkerId('supply'),
          position: _currentMarkerPos,
          icon:
              _vehicleIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          anchor: const Offset(0.5, 0.5),
          rotation: (_currentBearing + 270) % 360,
          flat: true,
          infoWindow: const InfoWindow(title: "Supply Vehicle"),
          zIndex: 2,
        ),
      };
    });
  }

  void _onNewTripData(TripModel trip) {
    final newEnd = LatLng(
      trip.supplyLocation.latitude,
      trip.supplyLocation.longitude,
    );
    final dest = LatLng(trip.destination.latitude, trip.destination.longitude);

    if (_currentMarkerPos.latitude == 0) {
      _currentMarkerPos = newEnd;
      _markerStartPos = newEnd;
      _markerEndPos = newEnd;
      _rebuildStaticMapElements(trip);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _autoZoomToFitBoth(newEnd, dest);
      });
    } else {
      _currentBearing = _calculateBearing(_currentMarkerPos, newEnd);
      _markerStartPos = _currentMarkerPos;
      _markerEndPos = newEnd;
      _markerAnimController.forward(from: 0.0);
    }

    _rebuildStaticMapElements(trip);
  }

  void _rebuildStaticMapElements(TripModel trip) {
    final dest = LatLng(trip.destination.latitude, trip.destination.longitude);
    _circles = {
      Circle(
        circleId: const CircleId('geofence'),
        center: dest,
        radius: trip.geofenceRadius,
        fillColor: _kBrand.withOpacity(0.12),
        strokeColor: _kBrand,
        strokeWidth: 2,
      ),
    };
    if (trip.polyline.isNotEmpty) {
      final points = trip.polyline
          .map((e) => LatLng(e.latitude, e.longitude))
          .toList();
      _polylines = {
        // Glow layer — wider, semi-transparent
        Polyline(
          polylineId: const PolylineId('route_glow'),
          points: points,
          color: _kBrand.withOpacity(0.25),
          width: 20,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          jointType: JointType.round,
          zIndex: 0,
        ),
        // Solid top layer
        Polyline(
          polylineId: const PolylineId('route'),
          points: points,
          color: _kBrand,
          width: 8,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          jointType: JointType.round,
          zIndex: 1,
        ),
      };
    }
  }

  bool _isEtaZero(String eta) {
    final lower = eta.toLowerCase().trim();
    return lower == '0' ||
        lower == '0 min' ||
        lower == '0 mins' ||
        lower == '0 minutes' ||
        lower == '< 1 min' ||
        lower.startsWith('0 ');
  }

  Future<void> _loadCustomMarkers() async {
    try {
      _vehicleIcon = await _resizeAssetImage(
        'asset/vechicle_indicator.png',
        width: 150,
        height: 150,
      );
    } catch (e) {
      debugPrint("Error loading vehicle asset: $e");
      _vehicleIcon = BitmapDescriptor.defaultMarkerWithHue(
        BitmapDescriptor.hueBlue,
      );
    }
    if (mounted) setState(() {});
  }

  Future<BitmapDescriptor> _resizeAssetImage(
    String assetPath, {
    required int width,
    required int height,
  }) async {
    final ByteData data = await rootBundle.load(assetPath);
    final ui.Codec codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: width,
      targetHeight: height,
    );
    final ui.FrameInfo fi = await codec.getNextFrame();
    final ByteData? byteData = await fi.image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    return BitmapDescriptor.fromBytes(byteData!.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<TrackingProvider>(
        builder: (context, provider, child) {
          final trip = provider.trip;

          if (trip != null) {
            final newEnd = LatLng(
              trip.supplyLocation.latitude,
              trip.supplyLocation.longitude,
            );
            if (newEnd != _markerEndPos) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _onNewTripData(trip);
              });
            }
          }

          if (provider.shouldShowAlert && !_isAlertVisible) {
            _isAlertVisible = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _showGeofenceAlert(context, provider);
            });
          }

          final screenHeight = MediaQuery.of(context).size.height;
          final bottomSheetHeight = screenHeight * 0.45;

          return Stack(
            children: [
              // 1. Full-Screen Google Map (white/default mode)
              Positioned.fill(child: _buildMap(bottomSheetHeight)),

              // 2. Fit Screen Button (Top Right)
              if (trip != null)
                Positioned(
                  top: MediaQuery.of(context).padding.top + 366,
                  right: 16,
                  child: _buildFitScreenButton(trip),
                ),

              // 4. Fixed Bottom Sheet
              if (trip != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: bottomSheetHeight,
                  child: _buildBottomSheetContent(trip),
                ),

              // 5. Loading / Error
              if (provider.isLoading && trip == null)
                const Center(child: CircularProgressIndicator()),
              if (provider.hasError)
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.white,
                    child: Text("Error: ${provider.errorMessage}"),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMap(double bottomPadding) {
    return GoogleMap(
      initialCameraPosition: const CameraPosition(
        target: LatLng(12.9716, 77.5946),
        zoom: 14,
        tilt: 45.0,
      ),
      markers: _markers,
      circles: _circles,
      polylines: _polylines,
      padding: EdgeInsets.only(bottom: bottomPadding),
      zoomControlsEnabled: false,
      myLocationButtonEnabled: false,
      compassEnabled: true,
      mapToolbarEnabled: false,
      buildingsEnabled: true,
      trafficEnabled: false,
      indoorViewEnabled: false,
      // White/default map — no custom style applied
      onMapCreated: (GoogleMapController controller) {
        _mapController = controller;
        if (!_mapControllerCompleter.isCompleted) {
          _mapControllerCompleter.complete(controller);
        }
        // Clear any previously applied style (ensure white/default mode)
        controller.setMapStyle(null);
      },
      onCameraMove: (_) {},
      onCameraMoveStarted: () {
        if (!_markerAnimController.isAnimating && _followMode) {
          setState(() => _followMode = false);
        }
      },
    );
  }

  Widget _buildFitScreenButton(TripModel trip) {
    return GestureDetector(
      onTap: () {
        if (_currentMarkerPos.latitude == 0) return;
        final dest = LatLng(
          trip.destination.latitude,
          trip.destination.longitude,
        );
        _autoZoomToFitBoth(_currentMarkerPos, dest);
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: const Icon(Icons.fit_screen, color: _kBrand, size: 24),
      ),
    );
  }

  Widget _buildBottomSheetContent(TripModel trip) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 15,
            offset: Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Navy Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_kBrand, _kBrandLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Deepak Sharma",
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        "Courier • 4.8 ⭐",
                        style: GoogleFonts.inter(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 50, // increase height
                  width: 50, // increase width
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(
                      12,
                    ), // adjust radius as you like
                    image: const DecorationImage(
                      image: AssetImage('asset/delu boy.jpg'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ETA & Status Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEtaZero(trip.eta) ? "Status" : "Arriving in",
                            style: GoogleFonts.inter(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(
                                _isEtaZero(trip.eta)
                                    ? Icons.check_circle
                                    : Icons.access_time_filled,
                                color: _isEtaZero(trip.eta)
                                    ? const Color(0xFF4CAF50)
                                    : _kBrand,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _isEtaZero(trip.eta) ? "Reached" : trip.eta,
                                style: GoogleFonts.inter(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _kBrand.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          "In Transit",
                          style: GoogleFonts.inter(
                            color: _kBrand,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // ── Package Status Timeline ──────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Package Status",
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            "Details",
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: Colors.grey,
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: Colors.grey,
                            size: 18,
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Timeline rows
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left column: icons + dashed connectors
                      Column(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              color: Color(0xFFef9b4c),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.electric_bike,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          _buildDashedLine(height: 110),
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.near_me,
                              color: Colors.grey.shade500,
                              size: 18,
                            ),
                          ),
                          _buildDashedLine(height: 56),
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.credit_card,
                              color: Colors.grey.shade500,
                              size: 18,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(width: 14),

                      // Right column: content
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Row 1: Picked Up ──
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Picked Up",
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      "30 minutes ago",
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  "22 May 3:45 PM",
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // Shipper card
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const CircleAvatar(
                                    radius: 20,
                                    backgroundColor: Colors.grey,
                                    backgroundImage: AssetImage(
                                      'asset/shipper image.jpg',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Your Shipper",
                                          style: GoogleFonts.inter(
                                            fontSize: 11,
                                            color: Colors.grey,
                                          ),
                                        ),
                                        Text(
                                          "Andrial Henry",
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () {},
                                    child: Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: _kBrand,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.call,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () {},
                                    child: Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: _kBrand,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.chat_bubble,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // ── Row 2: Delivery On ──
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Delivery On",
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      Text(
                                        "6391 Elgin St. Celina, UK",
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "22 May 4:15 PM",
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // ── Row 3: Payment Method ──
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Payment Method",
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      "Cash on Delivery",
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  "22 May 4:15 PM",
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleBtn(IconData icon) {
    return Container(
      width: 38,
      height: 38,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: _kBrand, size: 18),
    );
  }

  // Dashed vertical line for the timeline connector
  Widget _buildDashedLine({double height = 80}) {
    return SizedBox(
      width: 2,
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const dashHeight = 5.0;
          const dashSpace = 4.0;
          final totalHeight = constraints.maxHeight;
          final count = (totalHeight / (dashHeight + dashSpace)).floor();
          return Column(
            children: List.generate(
              count,
              (_) => Column(
                children: [
                  Container(
                    width: 2,
                    height: dashHeight,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: dashSpace),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showGeofenceAlert(BuildContext context, TrackingProvider provider) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Lottie.asset(
                'asset/lottie_asset/Delivery man with truck lottie animation.json',
                height: 150,
                repeat: true,
              ),
              const SizedBox(height: 20),
              Text(
                "Delivery Arrived!",
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  color: _kBrand,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                "The driver has reached the destination area.",
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    provider.markAlertAsSeen();
                    _isAlertVisible = false;
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kBrand,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    "Great!",
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
