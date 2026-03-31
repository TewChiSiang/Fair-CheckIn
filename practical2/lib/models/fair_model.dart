class Fair {
  final String name;
  final double latitude;
  final double longitude;
  final int points;

  Fair({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.points,
  });
}

// Mock data: A list of available fairs for the state-level initiative
final List<Fair> availableFairs = [
  Fair(
    name: "Southern Uni Education Fair",
    latitude: 1.5336,
    longitude: 103.6819,
    points: 50,
  ),
  Fair(
    name: "Johor Tech Job Expo",
    latitude: 1.4927, // Example coordinates (e.g., JB Sentral area)
    longitude: 103.7414,
    points: 100,
  ),
  Fair(
    name: "Skudai Career Exhibition",
    latitude: 1.5208, 
    longitude: 103.6660,
    points: 75,
  ),
];