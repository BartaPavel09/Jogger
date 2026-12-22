import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../services/route_service.dart';
import '../utils/route_utils.dart';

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
  late List<LatLng> _waypoints;
  late List<LatLng> _routePoints;
  StreamSubscription<Position>? _positionSubscription;
  bool _isTrackingGps = false;
  bool _isStartingGps = false;
  bool _isLocating = false;
  bool _isRouting = false;
  bool _snapToRoads = true;
  int _routeRequestId = 0;

  @override
  void initState() {
    super.initState();
    _waypoints = List<LatLng>.from(widget.initialPoints);
    _routePoints = List<LatLng>.from(widget.initialPoints);
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _emitRoutePoints(List<LatLng> routePoints) {
    setState(() => _routePoints = routePoints);
    widget.onPointsChanged(List<LatLng>.from(_routePoints));
  }

  Future<void> _updateWaypoints(List<LatLng> newWaypoints) async {
    final requestId = ++_routeRequestId;
    setState(() => _waypoints = newWaypoints);

    if (!_snapToRoads || newWaypoints.length < 2) {
      setState(() => _isRouting = false);
      _emitRoutePoints(List<LatLng>.from(newWaypoints));
      return;
    }

    setState(() => _isRouting = true);
    final snapped = await RouteService.fetchStreetRoute(newWaypoints);
    if (!mounted || requestId != _routeRequestId) return;

    setState(() => _isRouting = false);
    _emitRoutePoints(snapped);
  }

  void _handleMapTap(TapPosition tapPosition, LatLng point) {
    if (_isTrackingGps) return;
    _updateWaypoints([..._waypoints, point]);
  }

  void _undoPoint() {
    if (_waypoints.isEmpty) return;
    _updateWaypoints(_waypoints.sublist(0, _waypoints.length - 1));
  }

  void _clearPoints() {
    if (_waypoints.isEmpty && _routePoints.isEmpty) return;
    _routeRequestId++;
    setState(() {
      _waypoints = [];
      _isRouting = false;
    });
    _emitRoutePoints([]);
  }

  void _toggleSnapToRoads(bool value) {
    setState(() => _snapToRoads = value);
    if (_waypoints.length >= 2) {
      _updateWaypoints(List<LatLng>.from(_waypoints));
    }
  }

  Future<bool> _ensureLocationPermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showMessage(
          'Location services are disabled. Enable them in System Settings > Privacy & Security > Location Services.',
        );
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
        _showMessage(
          'Location permission denied permanently. Enable Jogger in System Settings > Privacy & Security > Location Services.',
        );
        return false;
      }
      return true;
    } catch (e) {
      _showMessage('Location unavailable: $e');
      return false;
    }
  }

  Future<Position?> _getCurrentPositionWithFallback() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (e) {
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) return lastKnown;
      } catch (_) {}
      _showMessage('Could not get location: $e');
      return null;
    }
  }

  Future<void> _centerOnCurrentLocation() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
    try {
      final allowed = await _ensureLocationPermission();
      if (!allowed) return;
      final position = await _getCurrentPositionWithFallback();
      if (position == null) return;
      final target = LatLng(position.latitude, position.longitude);
      _mapController.move(target, 15.0);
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
    if (_isStartingGps) return;

    setState(() => _isStartingGps = true);
    try {
      final allowed = await _ensureLocationPermission();
      if (!allowed || !mounted) return;

      final current = await _getCurrentPositionWithFallback();
      if (current == null || !mounted) return;

      final startPoint = LatLng(current.latitude, current.longitude);
      final shouldAddStart =
          RouteUtils.shouldRecordGpsPoint(_waypoints, startPoint);
      final updatedWaypoints =
          shouldAddStart ? [..._waypoints, startPoint] : _waypoints;
      final updatedRoute =
          shouldAddStart ? [..._routePoints, startPoint] : _routePoints;

      _routeRequestId++;
      setState(() {
        _isTrackingGps = true;
        _isRouting = false;
        _waypoints = updatedWaypoints;
        _routePoints = updatedRoute;
      });
      if (shouldAddStart) {
        widget.onPointsChanged(List<LatLng>.from(_routePoints));
      }
      _mapController.move(startPoint, 16.0);

      const settings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      );

      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: settings,
      ).listen(
        (position) {
          if (!mounted || !_isTrackingGps) return;
          final next = LatLng(position.latitude, position.longitude);
          // Skip duplicate or jittery readings from the GPS stream while standing still.
          if (!RouteUtils.shouldRecordGpsPoint(_waypoints, next)) return;

          final nextWaypoints = [..._waypoints, next];
          final nextRoute = [..._routePoints, next];
          setState(() {
            _waypoints = nextWaypoints;
            _routePoints = nextRoute;
          });
          widget.onPointsChanged(List<LatLng>.from(_routePoints));
          _mapController.move(next, _mapController.camera.zoom);
        },
        onError: (e) {
          if (!mounted) return;
          _showMessage('GPS signal lost: $e');
          _positionSubscription?.cancel();
          _positionSubscription = null;
          setState(() => _isTrackingGps = false);
        },
      );
    } finally {
      if (mounted) setState(() => _isStartingGps = false);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  List<Marker> _buildMarkers() {
    if (_waypoints.isEmpty) return [];
    final showFinish = RouteUtils.shouldShowFinishMarker(_waypoints);
    final markers = <Marker>[];

    if (_waypoints.length > 2 && !_isTrackingGps && showFinish) {
      for (int i = 1; i < _waypoints.length - 1; i++) {
        markers.add(
          Marker(
            point: _waypoints[i],
            width: 14,
            height: 14,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.blue, width: 2.5),
              ),
            ),
          ),
        );
      }
    }

    markers.add(
      Marker(
        point: _waypoints.first,
        width: 36,
        height: 36,
        alignment: Alignment.topCenter,
        child: const Icon(Icons.location_on, color: Colors.green, size: 36),
      ),
    );

    if (showFinish) {
      markers.add(
        Marker(
          point: _waypoints.last,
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
    final center = _waypoints.isNotEmpty ? _waypoints.last : _defaultCenter;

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
            Row(
              children: [
                if (_isRouting)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                Text(
                  '${_waypoints.length} ${_waypoints.length == 1 ? 'point' : 'points'}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _isTrackingGps
              ? 'Live GPS active — move to record your route.'
              : _snapToRoads
                  ? 'Tap Start and Finish (plus optional stops) — route snaps to streets.'
                  : 'Tap the map to draw straight segments, or use live GPS.',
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
                if (_routePoints.length > 1)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _routePoints,
                        color: Colors.blue,
                        strokeWidth: 4.5,
                      ),
                    ],
                  ),
                if (_waypoints.isNotEmpty) MarkerLayer(markers: _buildMarkers()),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: _isStartingGps ? null : _toggleGpsTracking,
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
            FilterChip(
              label: const Text('Snap to streets'),
              selected: _snapToRoads,
              onSelected: _isTrackingGps ? null : _toggleSnapToRoads,
            ),
            OutlinedButton.icon(
              onPressed:
                  (_waypoints.isEmpty || _isTrackingGps) ? null : _undoPoint,
              icon: const Icon(Icons.undo, size: 18),
              label: const Text('Undo'),
            ),
            OutlinedButton.icon(
              onPressed:
                  (_waypoints.isEmpty || _isTrackingGps) ? null : _clearPoints,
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
