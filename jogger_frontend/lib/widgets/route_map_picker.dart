import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class RouteMapPicker extends StatefulWidget {
  final List<LatLng> initialPoints;
  final ValueChanged<List<LatLng>> onPointsChanged;

  const RouteMapPicker({
    super.key,
    this.initialPoints = const [],
    required this.onPointsChanged,
  });

  @override
  State<RouteMapPicker> createState() => _RouteMapPickerState();
}

class _RouteMapPickerState extends State<RouteMapPicker> {
  static const LatLng _defaultCenter = LatLng(45.7489, 21.2087);

  final MapController _mapController = MapController();
  late List<LatLng> _points;
  StreamSubscription<Position>? _positionSubscription;
  bool _isTrackingGps = false;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    _points = List<LatLng>.from(widget.initialPoints);
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _updatePoints(List<LatLng> newPoints) {
    setState(() => _points = newPoints);
    widget.onPointsChanged(List<LatLng>.from(_points));
  }

  void _handleMapTap(TapPosition tapPosition, LatLng point) {
    if (_isTrackingGps) return;
    _updatePoints([..._points, point]);
  }

  void _undoPoint() {
    if (_points.isEmpty) return;
    _updatePoints(_points.sublist(0, _points.length - 1));
  }

  void _clearPoints() {
    if (_points.isEmpty) return;
    _updatePoints([]);
  }

  Future<bool> _ensureLocationPermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showMessage('Location services are disabled.');
        return false;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        _showMessage('Location permission denied.');
        return false;
      }
      if (permission == LocationPermission.deniedForever) {
        _showMessage('Location permission permanently denied in settings.');
        return false;
      }
      return true;
    } catch (e) {
      _showMessage('Location is not available on this device.');
      return false;
    }
  }

  Future<void> _centerOnCurrentLocation() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
    try {
      final allowed = await _ensureLocationPermission();
      if (!allowed) return;
      final position = await Geolocator.getCurrentPosition();
      final target = LatLng(position.latitude, position.longitude);
      _mapController.move(target, 15.0);
    } catch (_) {
      _showMessage('Could not get current location.');
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _toggleGpsTracking() async {
    if (_isTrackingGps) {
      await _positionSubscription?.cancel();
      _positionSubscription = null;
      if (mounted) setState(() => _isTrackingGps = false);
      return;
    }

    final allowed = await _ensureLocationPermission();
    if (!allowed) return;

    try {
      final current = await Geolocator.getCurrentPosition();
      final startPoint = LatLng(current.latitude, current.longitude);
      _updatePoints([..._points, startPoint]);
      _mapController.move(startPoint, 16.0);
    } catch (_) {
      _showMessage('Could not start GPS tracking.');
      return;
    }

    setState(() => _isTrackingGps = true);

    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    );

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: settings,
    ).listen(
      (position) {
        if (!mounted) return;
        final next = LatLng(position.latitude, position.longitude);
        _updatePoints([..._points, next]);
        _mapController.move(next, _mapController.camera.zoom);
      },
      onError: (_) {
        if (!mounted) return;
        _showMessage('GPS signal lost. Stopped tracking.');
        _positionSubscription?.cancel();
        _positionSubscription = null;
        setState(() => _isTrackingGps = false);
      },
    );
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  List<Marker> _buildMarkers() {
    if (_points.isEmpty) return [];
    final markers = <Marker>[
      Marker(
        point: _points.first,
        width: 36,
        height: 36,
        alignment: Alignment.topCenter,
        child: const Icon(Icons.location_on, color: Colors.green, size: 36),
      ),
    ];
    if (_points.length > 1) {
      markers.add(
        Marker(
          point: _points.last,
          width: 36,
          height: 36,
          alignment: Alignment.topCenter,
          child: const Icon(Icons.location_on, color: Colors.red, size: 36),
        ),
      );
    }
    return markers;
  }

  @override
  Widget build(BuildContext context) {
    final center = _points.isNotEmpty ? _points.last : _defaultCenter;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Route Map (optional)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              '${_points.length} ${_points.length == 1 ? 'point' : 'points'}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _isTrackingGps
              ? 'Live GPS active — move to record your route.'
              : 'Tap the map to plot Start, path, and Finish, or use live GPS.',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 260,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(12),
            ),
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: 13.5,
                onTap: _handleMapTap,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.pavel.jogger',
                ),
                if (_points.length > 1)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _points,
                        color: Colors.blue,
                        strokeWidth: 4.5,
                      ),
                    ],
                  ),
                if (_points.isNotEmpty) MarkerLayer(markers: _buildMarkers()),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton.icon(
              onPressed: _toggleGpsTracking,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isTrackingGps ? Colors.red : Colors.blue,
                foregroundColor: Colors.white,
              ),
              icon: Icon(
                _isTrackingGps ? Icons.stop : Icons.my_location,
                size: 18,
              ),
              label: Text(_isTrackingGps ? 'Stop GPS' : 'Start GPS'),
            ),
            OutlinedButton.icon(
              onPressed: _isLocating ? null : _centerOnCurrentLocation,
              icon: const Icon(Icons.gps_fixed, size: 18),
              label: const Text('Center'),
            ),
            OutlinedButton.icon(
              onPressed: (_points.isEmpty || _isTrackingGps) ? null : _undoPoint,
              icon: const Icon(Icons.undo, size: 18),
              label: const Text('Undo'),
            ),
            OutlinedButton.icon(
              onPressed: (_points.isEmpty || _isTrackingGps)
                  ? null
                  : _clearPoints,
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Clear'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.location_on, color: Colors.green, size: 16),
            const SizedBox(width: 2),
            Text('Start', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
            const SizedBox(width: 12),
            const Icon(Icons.location_on, color: Colors.red, size: 16),
            const SizedBox(width: 2),
            Text('Finish', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
            const SizedBox(width: 12),
            Container(width: 16, height: 3, color: Colors.blue),
            const SizedBox(width: 4),
            Text('Path', style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
          ],
        ),
      ],
    );
  }
}
