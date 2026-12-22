import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RouteService {
  static const String _osrmBaseUrl =
      'https://router.project-osrm.org/route/v1/foot';

  /// Fetches a street-following foot route through [waypoints] using OSRM.
  /// Returns the original [waypoints] if fewer than 2 points or if routing fails.
  static Future<List<LatLng>> fetchStreetRoute(List<LatLng> waypoints) async {
    if (waypoints.length < 2) return List<LatLng>.from(waypoints);

    final coords = waypoints
        .map((p) => '${p.longitude.toStringAsFixed(6)},${p.latitude.toStringAsFixed(6)}')
        .join(';');

    final uri = Uri.parse(
      '$_osrmBaseUrl/$coords?overview=full&geometries=geojson',
    );

    try {
      final response = await http
          .get(uri, headers: {'User-Agent': 'JoggerApp/1.0'})
          .timeout(const Duration(seconds: 6));

      if (response.statusCode != 200) {
        return List<LatLng>.from(waypoints);
      }

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) {
        return List<LatLng>.from(waypoints);
      }

      final routes = data['routes'];
      if (routes is! List || routes.isEmpty) {
        return List<LatLng>.from(waypoints);
      }

      final geometry = routes.first['geometry'];
      final coordinates = geometry?['coordinates'];
      if (coordinates is! List || coordinates.isEmpty) {
        return List<LatLng>.from(waypoints);
      }

      final snapped = <LatLng>[];
      for (final item in coordinates) {
        if (item is List && item.length >= 2) {
          final lng = (item[0] as num).toDouble();
          final lat = (item[1] as num).toDouble();
          snapped.add(LatLng(lat, lng));
        }
      }

      return snapped.length >= 2 ? snapped : List<LatLng>.from(waypoints);
    } catch (_) {
      return List<LatLng>.from(waypoints);
    }
  }
}
