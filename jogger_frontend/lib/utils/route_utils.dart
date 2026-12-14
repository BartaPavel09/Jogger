import 'dart:convert';
import 'package:latlong2/latlong.dart';

class RouteUtils {
  static const Distance _distance = Distance();

  static List<LatLng> parsePoints(String? routePoints) {
    if (routePoints == null || routePoints.trim().isEmpty) {
      return [];
    }
    try {
      final decoded = jsonDecode(routePoints);
      if (decoded is! List) return [];
      final points = <LatLng>[];
      for (final item in decoded) {
        if (item is List && item.length >= 2) {
          final lat = (item[0] as num).toDouble();
          final lng = (item[1] as num).toDouble();
          points.add(LatLng(lat, lng));
        }
      }
      return points;
    } catch (_) {
      return [];
    }
  }

  static String? encodePoints(List<LatLng> points) {
    if (points.isEmpty) return null;
    final data = points
        .map((p) => [
              double.parse(p.latitude.toStringAsFixed(6)),
              double.parse(p.longitude.toStringAsFixed(6)),
            ])
        .toList();
    return jsonEncode(data);
  }

  static double calculateDistanceKm(List<LatLng> points) {
    if (points.length < 2) return 0.0;
    double totalMeters = 0.0;
    for (int i = 0; i < points.length - 1; i++) {
      totalMeters += _distance.as(LengthUnit.Meter, points[i], points[i + 1]);
    }
    return double.parse((totalMeters / 1000.0).toStringAsFixed(2));
  }
}
