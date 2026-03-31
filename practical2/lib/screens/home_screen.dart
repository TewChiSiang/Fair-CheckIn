import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/fair_model.dart';
import '../services/location_service.dart';
import '../services/storage_service.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();

  String addressText = 'Locating...';
  double? currentLat;
  double? currentLng;
  int totalPoints = 0;

  Fair? nearestFair;
  double distanceToNearest = double.infinity;
  bool isAtFair = false;
  bool hasAlreadyCheckedIn =
      false; // Tracks if user already has points for this fair
  static const double allowedRadius = 500;

  @override
  void initState() {
    super.initState();
    _loadTotalPoints();
    _getLocation();
  }

  Future<void> _loadTotalPoints() async {
    int points = await StorageService.getTotalPoints();
    setState(() {
      totalPoints = points;
    });
  }

  Future<void> _getLocation() async {
    setState(() {
      addressText = "Getting location...";
    });
    try {
      final position = await _locationService.getCurrentLocation();
      final address = await _locationService.getAddressFromCoordinates(
        position,
      );
      setState(() {
        currentLat = position.latitude;
        currentLng = position.longitude;
        addressText = address;
      });
      _mapController.move(LatLng(position.latitude, position.longitude), 12.5);
      _calculateNearestFair();
    } catch (e) {
      setState(() {
        addressText = "Error getting location";
      });
    }
  }

  void _calculateNearestFair() async {
    if (currentLat == null || currentLng == null) return;
    double minDistance = double.infinity;
    Fair? closestFair;

    for (var fair in availableFairs) {
      double distance = Geolocator.distanceBetween(
        currentLat!,
        currentLng!,
        fair.latitude,
        fair.longitude,
      );
      if (distance < minDistance) {
        minDistance = distance;
        closestFair = fair;
      }
    }

    // Check history to see if they've already been here
    bool alreadyCheckedIn = false;
    if (closestFair != null) {
      alreadyCheckedIn = await StorageService.hasCheckedIn(closestFair.name);
    }

    setState(() {
      nearestFair = closestFair;
      distanceToNearest = minDistance;
      isAtFair = minDistance <= allowedRadius;
      hasAlreadyCheckedIn = alreadyCheckedIn;
    });
  }

  Future<void> _handleJoinFair() async {
    if (nearestFair == null) return;

    if (hasAlreadyCheckedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: Colors.orange.shade800,
          content: Row(
            children: [
              const Icon(Icons.info_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "You already checked into ${nearestFair!.name} today!",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
      return; // Stop code here, no points added
    }

    // GUARD 2: Strict Distance Validation
    if (!isAtFair) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: Colors.red.shade800,
          content: const Row(
            children: [
              Icon(Icons.error_outline, color: Colors.white),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Too far away! You must be within 500m to check in.",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
      return; // Stop code here, no points added
    }

    // SUCCESS: If it passes both guards above, add the points!
    await StorageService.joinFair(nearestFair!.name, nearestFair!.points);
    await _loadTotalPoints();

    setState(() {
      hasAlreadyCheckedIn = true; // Update UI instantly
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: Colors.green.shade800,
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "Successfully joined! +${nearestFair!.points} pts",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    LatLng mapCenter = LatLng(currentLat ?? 1.5336, currentLng ?? 103.6819);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: colorScheme.primary.withValues(alpha: 0.95),
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Fair Explorer',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            color: Colors.white,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                const SizedBox(width: 6),
                Text(
                  "$totalPoints Pts",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.15),
              ),
              child: const Icon(
                Icons.history_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            tooltip: 'View History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HistoryScreen()),
              ).then((_) {
                _loadTotalPoints();
                _calculateNearestFair(); // <--- CRITICAL: Re-checks if the fair was deleted to unlock the button!
              });
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(initialCenter: mapCenter, initialZoom: 12.5),
            children: [
              TileLayer(
                urlTemplate:
                    "https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png",
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'com.example.fair_app',
              ),
              CircleLayer(
                circles: availableFairs.map((fair) {
                  bool isNearest = fair == nearestFair;
                  return CircleMarker(
                    point: LatLng(fair.latitude, fair.longitude),
                    radius: allowedRadius,
                    useRadiusInMeter: true,
                    color: isNearest
                        ? colorScheme.secondary.withValues(alpha: 0.15)
                        : Colors.transparent,
                    borderColor: isNearest
                        ? colorScheme.secondary.withValues(alpha: 0.8)
                        : Colors.transparent,
                    borderStrokeWidth: 2,
                  );
                }).toList(),
              ),
              MarkerLayer(
                markers: availableFairs.map((fair) {
                  bool isNearest = fair == nearestFair;
                  return Marker(
                    point: LatLng(fair.latitude, fair.longitude),
                    width: isNearest ? 56 : 40,
                    height: isNearest ? 56 : 40,
                    alignment: Alignment.center,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      decoration: BoxDecoration(
                        color: isNearest ? colorScheme.secondary : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isNearest
                              ? Colors.white
                              : Colors.grey.shade300,
                          width: isNearest ? 3 : 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isNearest
                                ? colorScheme.secondary.withValues(alpha: 0.4)
                                : Colors.black.withValues(alpha: 0.1),
                            blurRadius: isNearest ? 12 : 6,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        isNearest
                            ? Icons.star_rounded
                            : Icons.storefront_rounded,
                        color: isNearest ? Colors.white : Colors.grey.shade500,
                        size: isNearest ? 30 : 20,
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (currentLat != null && currentLng != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(currentLat!, currentLng!),
                      width: 60,
                      height: 60,
                      alignment: Alignment.center,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.blue.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: Colors.blueAccent,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),

          Positioned(
            bottom: 310,
            right: 16,
            child: FloatingActionButton(
              mini: true,
              backgroundColor: Colors.white,
              elevation: 4,
              onPressed: _getLocation,
              child: Icon(
                Icons.my_location_rounded,
                color: colorScheme.primary,
              ),
            ),
          ),

          Positioned(
            bottom: 24,
            left: 16,
            right: 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.place_rounded,
                            color: colorScheme.primary.withValues(alpha: 0.7),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "YOUR LOCATION",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade500,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  addressText,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    if (nearestFair != null) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withValues(
                                alpha: 0.08,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              Icons.storefront_rounded,
                              color: colorScheme.primary,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nearestFair!.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                    color: Colors.black87,
                                  ),
                                  maxLines: 2,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    _buildStatusText(
                                      icon: Icons.stars_rounded,
                                      text: "${nearestFair!.points} Pts",
                                      color: colorScheme.secondary,
                                    ),
                                    const SizedBox(width: 12),
                                    _buildStatusText(
                                      icon: Icons.route_rounded,
                                      text:
                                          "${distanceToNearest.toStringAsFixed(0)}m",
                                      color: Colors.blueGrey,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ] else ...[
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                    ],

                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          if (!hasAlreadyCheckedIn) // Only show glowing shadow if active
                            BoxShadow(
                              color: isAtFair
                                  ? colorScheme.secondary.withValues(alpha: 0.3)
                                  : colorScheme.primary.withValues(alpha: 0.2),
                              blurRadius: 15,
                              offset: const Offset(0, 8),
                            ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _handleJoinFair,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: hasAlreadyCheckedIn
                              ? Colors
                                    .orange
                                    .shade400 // Nice orange warning color instead of dead grey
                              : (isAtFair
                                    ? colorScheme.secondary
                                    : colorScheme.primary),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              hasAlreadyCheckedIn
                                  ? Icons.how_to_reg_rounded
                                  : (isAtFair
                                        ? Icons.login_rounded
                                        : Icons.location_off_rounded),
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              hasAlreadyCheckedIn
                                  ? 'Checked In'
                                  : (isAtFair ? 'Check In Now' : 'Check In'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusText({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
