import 'package:latlong2/latlong.dart';
import '../utils/route_utils.dart';

class Activity {
  final int id;
  final double distanceKm;
  final int durationSec;
  final int calories;
  final DateTime date;
  final String? route;
  final String? routePoints;
  final double pace;
  final int? runnerId;
  final String? runnerUsername;

  Activity({
    required this.id,
    required this.distanceKm,
    required this.durationSec,
    required this.calories,
    required this.date,
    this.route,
    this.routePoints,
    required this.pace,
    this.runnerId,
    this.runnerUsername,
  });

  factory Activity.fromJson(Map<String, dynamic> json) {
    return Activity(
      id: json['id'],
      distanceKm: (json['distanceKm'] as num).toDouble(),
      durationSec: json['durationSec'],
      calories: json['calories'],
      date: DateTime.parse(json['date']),
      route: json['route'],
      routePoints: json['routePoints'],
      pace: (json['pace'] as num).toDouble(),
      runnerId: json['runnerId'],
      runnerUsername: json['runnerUsername'] ?? json['username'],
    );
  }

  List<LatLng> get parsedRoutePoints => RouteUtils.parsePoints(routePoints);

  bool get hasRouteMap => parsedRoutePoints.isNotEmpty;

  String get durationFormatted {
    final minutes = durationSec ~/ 60;
    return '$minutes min';
  }

  String get paceFormatted {
    return '$pace min/km';
  }
}
