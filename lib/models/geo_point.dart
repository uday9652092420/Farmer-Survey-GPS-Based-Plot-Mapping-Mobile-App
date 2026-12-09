import 'dart:math' as math;

class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  Map<String, double> toJson() =>
      {'latitude': latitude, 'longitude': longitude};

  factory GeoPoint.fromJson(Map<String, dynamic> json) => GeoPoint(
        (json['latitude'] as num).toDouble(),
        (json['longitude'] as num).toDouble(),
      );
}

double polygonAreaSquareMeters(List<GeoPoint> points) {
  if (points.length < 3) return 0;
  const earthRadius = 6378137.0;
  var total = 0.0;
  for (var i = 0; i < points.length; i++) {
    final current = points[i];
    final next = points[(i + 1) % points.length];
    total += (next.longitude - current.longitude) *
        math.pi /
        180 *
        (2 + _sinRadians(current.latitude) + _sinRadians(next.latitude));
  }
  return total.abs() * earthRadius * earthRadius / 2;
}

double _sinRadians(double degrees) => math.sin(degrees * math.pi / 180);

String formatArea(double squareMeters) {
  final hectares = squareMeters / 10000;
  final acres = squareMeters / 4046.8564224;
  return '${squareMeters.toStringAsFixed(0)} m² · ${hectares.toStringAsFixed(2)} ha · ${acres.toStringAsFixed(2)} ac';
}
