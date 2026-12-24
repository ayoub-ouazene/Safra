typedef TripCoordinates = ({double latitude, double longitude});

const mercatorLatitudeLimit = 85.05112878;

TripCoordinates? readTripCoordinates(
  Map<String, dynamic> json,
  String endpoint,
) {
  final latitude = json['${endpoint}_latitude'];
  final longitude = json['${endpoint}_longitude'];
  if (latitude is! num ||
      longitude is! num ||
      !latitude.isFinite ||
      !longitude.isFinite ||
      latitude.abs() > 90 ||
      longitude.abs() > 180) {
    return null;
  }
  return (latitude: latitude.toDouble(), longitude: longitude.toDouble());
}

Map<String, double?> tripCoordinateFields(
  String endpoint,
  TripCoordinates? point,
) => {
  '${endpoint}_latitude': point?.latitude,
  '${endpoint}_longitude': point?.longitude,
};
