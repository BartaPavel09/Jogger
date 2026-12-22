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
      totalMeters += distanceMeters(points[i], points[i + 1]);
    }
    return double.parse((totalMeters / 1000.0).toStringAsFixed(2));
  }

  static const double minGpsPointDistanceMeters = 5.0;
  static const double minLoopFinishDistanceMeters = 10.0;

  static double distanceMeters(LatLng a, LatLng b) {
    if (a.latitude == b.latitude && a.longitude == b.longitude) {
      return 0.0;
    }
    return _distance.as(LengthUnit.Meter, a, b);
  }

  static bool shouldRecordGpsPoint(
    List<LatLng> existingPoints,
    LatLng candidate, {
    double minDistanceMeters = minGpsPointDistanceMeters,
  }) {
    if (existingPoints.isEmpty) return true;
    final last = existingPoints.last;
    if (last.latitude == candidate.latitude &&
        last.longitude == candidate.longitude) {
      return false;
    }
    return distanceMeters(last, candidate) >= minDistanceMeters;
  }

  static bool shouldShowFinishMarker(
    List<LatLng> waypoints, {
    double minDistanceMeters = minGpsPointDistanceMeters,
    double minLoopDistanceMeters = minLoopFinishDistanceMeters,
  }) {
    if (waypoints.length < 2) return false;
    final start = waypoints.first;
    final endDistance = distanceMeters(start, waypoints.last);
    if (endDistance >= minDistanceMeters) {
      return true;
    }
    if (waypoints.length > 2) {
      double maxDistanceFromStart = 0.0;
      for (int i = 1; i < waypoints.length; i++) {
        final d = distanceMeters(start, waypoints[i]);
        if (d > maxDistanceFromStart) {
          maxDistanceFromStart = d;
        }
      }
      return maxDistanceFromStart >= minLoopDistanceMeters;
    }
    return false;
  }
}
