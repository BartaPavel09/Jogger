import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import '../models/activity.dart';

class RunMapScreen extends StatelessWidget {
  final Activity activity;

  const RunMapScreen({super.key, required this.activity});

  @override
  Widget build(BuildContext context) {
    final points = activity.parsedRoutePoints;
    final formattedDate = DateFormat('MMM dd, yyyy').format(activity.date);

    return Scaffold(
      appBar: AppBar(
        title: Text(activity.route ?? 'Run Map'),
      ),
      body: Column(
        children: [
          Expanded(
            child: points.isEmpty
                ? const Center(
                    child: Text('No map route recorded for this run.'),
                  )
                : FlutterMap(
                    options: _buildMapOptions(points),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.pavel.jogger',
                      ),
                      if (points.length > 1)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: points,
                              color: Colors.blue,
                              strokeWidth: 5.0,
                            ),
                          ],
                        ),
                      MarkerLayer(markers: _buildMarkers(points)),
                    ],
                  ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          activity.route ?? 'Run',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        formattedDate,
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statItem('Distance', '${activity.distanceKm} km'),
                      _statItem('Duration', activity.durationFormatted),
                      _statItem('Pace', activity.paceFormatted),
                      _statItem('Calories', '${activity.calories} kcal'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_on, color: Colors.green, size: 18),
                      const SizedBox(width: 2),
                      const Text('Start', style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 16),
                      const Icon(Icons.location_on, color: Colors.red, size: 18),
                      const SizedBox(width: 2),
                      const Text('Finish', style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 16),
                      Container(width: 20, height: 4, color: Colors.blue),
                      const SizedBox(width: 4),
                      const Text('Route', style: TextStyle(fontSize: 12)),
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

  MapOptions _buildMapOptions(List<LatLng> points) {
    final bounds = LatLngBounds.fromPoints(points);
    final isSingleSpot =
        bounds.north == bounds.south && bounds.east == bounds.west;
    if (isSingleSpot) {
      return MapOptions(initialCenter: points.first, initialZoom: 15.0);
    }
    return MapOptions(
      initialCameraFit: CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(48),
      ),
    );
  }

  List<Marker> _buildMarkers(List<LatLng> points) {
    final markers = <Marker>[
      Marker(
        point: points.first,
        width: 40,
        height: 40,
        alignment: Alignment.topCenter,
        child: const Icon(Icons.location_on, color: Colors.green, size: 40),
      ),
    ];
    if (points.length > 1) {
      markers.add(
        Marker(
          point: points.last,
          width: 40,
          height: 40,
          alignment: Alignment.topCenter,
          child: const Icon(Icons.location_on, color: Colors.red, size: 40),
        ),
      );
    }
    return markers;
  }

  Widget _statItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
