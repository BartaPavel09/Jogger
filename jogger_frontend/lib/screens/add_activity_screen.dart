import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import '../services/api_service.dart';
import '../utils/route_utils.dart';
import '../widgets/route_map_picker.dart';

class AddActivityScreen extends StatefulWidget {
  const AddActivityScreen({super.key});

  @override
  State<AddActivityScreen> createState() => _AddActivityScreenState();
}

class _AddActivityScreenState extends State<AddActivityScreen> {
  final _distanceController = TextEditingController();
  final _durationController = TextEditingController();
  final _routeController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  List<LatLng> _routePoints = [];
  final _apiService = ApiService();
  bool _isLoading = false;

  @override
  void dispose() {
    _distanceController.dispose();
    _durationController.dispose();
    _routeController.dispose();
    super.dispose();
  }

  void _onRoutePointsChanged(List<LatLng> points) {
    final hadPath = _routePoints.length >= 2;
    setState(() => _routePoints = points);

    if (points.length >= 2) {
      final km = RouteUtils.calculateDistanceKm(points);
      _distanceController.text = km.toStringAsFixed(2);
    } else if (hadPath) {
      _distanceController.clear();
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submitData() async {
    if (_distanceController.text.isEmpty || _durationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter distance and duration')),
      );
      return;
    }

    final distance = double.tryParse(_distanceController.text.trim());
    final minutes = int.tryParse(_durationController.text.trim());
    if (distance == null || distance <= 0 || minutes == null || minutes <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Distance and duration must be positive numbers'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = await _apiService.getCurrentUser();
      if (user == null) throw Exception("User not found");

      final seconds = minutes * 60;

      final routeName = _routeController.text.trim().isEmpty
          ? null
          : _routeController.text.trim();

      final encodedPoints = RouteUtils.encodePoints(_routePoints);

      await _apiService.addActivity(
        user.id,
        distance,
        seconds,
        _selectedDate,
        routeName,
        routePoints: encodedPoints,
      );

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Activity')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            RouteMapPicker(onPointsChanged: _onRoutePointsChanged),
            const SizedBox(height: 20),

            TextField(
              controller: _distanceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Distance (km)',
                helperText: 'Auto-filled from map path (editable)',
                suffixText: 'km',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _durationController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Duration (minutes)',
                suffixText: 'min',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _routeController,
              decoration: const InputDecoration(
                labelText: 'Route Name (optional)',
                hintText: 'e.g. Morning Jog, Park Run',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.map),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: Text(
                    'Date: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
                TextButton(
                  onPressed: _pickDate,
                  child: const Text('Change Date'),
                ),
              ],
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _submitData,
                      child: const Text(
                        'Save Run',
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
