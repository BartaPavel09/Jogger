import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:jogger_frontend/models/activity.dart';
import 'package:jogger_frontend/models/search_user.dart';
import 'package:jogger_frontend/models/leaderboard_entry.dart';
import 'package:jogger_frontend/utils/route_utils.dart';

void main() {
  group('Model Serialization Tests', () {
    test('Activity deserializes correctly with runner info', () {
      final json = {
        'id': 1,
        'distanceKm': 5.25,
        'durationSec': 1800,
        'calories': 350,
        'date': '2026-11-15',
        'route': 'Morning Run',
        'pace': 5.71,
        'runnerId': 42,
        'runnerUsername': 'runner_john',
      };

      final activity = Activity.fromJson(json);

      assertEquals(activity.id, 1);
      assertEquals(activity.distanceKm, 5.25);
      assertEquals(activity.durationSec, 1800);
      assertEquals(activity.calories, 350);
      assertEquals(activity.route, 'Morning Run');
      assertEquals(activity.runnerId, 42);
      assertEquals(activity.runnerUsername, 'runner_john');
      assertEquals(activity.durationFormatted, '30 min');
      assertEquals(activity.paceFormatted, '5.71 min/km');
      assertEquals(activity.hasRouteMap, false);
    });

    test('Activity deserializes routePoints correctly', () {
      final json = {
        'id': 2,
        'distanceKm': 2.0,
        'durationSec': 600,
        'calories': 140,
        'date': '2026-12-21',
        'route': 'Park Loop',
        'routePoints': '[[45.7489,21.2087],[45.7589,21.2187]]',
        'pace': 5.0,
      };

      final activity = Activity.fromJson(json);

      assertEquals(activity.hasRouteMap, true);
      assertEquals(activity.parsedRoutePoints.length, 2);
      assertEquals(activity.parsedRoutePoints.first.latitude, 45.7489);
      assertEquals(activity.parsedRoutePoints.last.longitude, 21.2187);
    });

    test('SearchUser deserializes correctly', () {
      final json = {
        'id': 7,
        'username': 'speedy',
        'email': 'speedy@run.com',
        'role': 'USER',
        'following': true,
      };

      final user = SearchUser.fromJson(json);

      assertEquals(user.id, 7);
      assertEquals(user.username, 'speedy');
      assertEquals(user.email, 'speedy@run.com');
      assertEquals(user.isFollowing, true);
    });

    test('LeaderboardEntry deserializes correctly', () {
      final json = {
        'rank': 1,
        'runnerId': 10,
        'username': 'champion',
        'totalDistanceKm': 150.5,
        'totalRuns': 25,
      };

      final entry = LeaderboardEntry.fromJson(json);

      assertEquals(entry.rank, 1);
      assertEquals(entry.runnerId, 10);
      assertEquals(entry.username, 'champion');
      assertEquals(entry.totalDistanceKm, 150.5);
      assertEquals(entry.totalRuns, 25);
    });
  });

  group('RouteUtils Tests', () {
    test('encodePoints and parsePoints round-trip cleanly', () {
      final points = [
        const LatLng(45.748912, 21.208734),
        const LatLng(45.752000, 21.215000),
      ];

      final encoded = RouteUtils.encodePoints(points);
      final parsed = RouteUtils.parsePoints(encoded);

      expect(encoded, isNotNull);
      expect(parsed.length, 2);
      expect(parsed.first.latitude, closeTo(45.748912, 0.00001));
      expect(parsed.last.longitude, closeTo(21.215000, 0.00001));
    });

    test('encodePoints returns null for empty list and parsePoints handles invalid JSON', () {
      expect(RouteUtils.encodePoints([]), isNull);
      expect(RouteUtils.parsePoints(null), isEmpty);
      expect(RouteUtils.parsePoints('not json'), isEmpty);
    });

    test('calculateDistanceKm computes positive route distance', () {
      final points = [
        const LatLng(45.7489, 21.2087),
        const LatLng(45.7579, 21.2087),
      ];

      final km = RouteUtils.calculateDistanceKm(points);

      expect(km, greaterThan(0.9));
      expect(km, lessThan(1.1));
      expect(RouteUtils.calculateDistanceKm([points.first]), 0.0);
    });

    test('shouldRecordGpsPoint filters duplicates and nearby GPS noise', () {
      const start = LatLng(45.748900, 21.208700);
      const twoMetersAway = LatLng(45.748918, 21.208700);
      const tenMetersAway = LatLng(45.748990, 21.208700);

      expect(RouteUtils.shouldRecordGpsPoint([], start), isTrue);
      expect(RouteUtils.shouldRecordGpsPoint([start], start), isFalse);
      expect(RouteUtils.shouldRecordGpsPoint([start], twoMetersAway), isFalse);
      expect(RouteUtils.shouldRecordGpsPoint([start], tenMetersAway), isTrue);
    });

    test('shouldShowFinishMarker hides red pin until runner moves or completes a loop', () {
      const start = LatLng(45.748900, 21.208700);
      const twoMetersAway = LatLng(45.748918, 21.208700);
      const threeMetersAway = LatLng(45.748927, 21.208700);
      const tenMetersAway = LatLng(45.748990, 21.208700);
      const fiftyMetersAway = LatLng(45.749350, 21.208700);

      expect(RouteUtils.shouldShowFinishMarker([]), isFalse);
      expect(RouteUtils.shouldShowFinishMarker([start]), isFalse);
      expect(RouteUtils.shouldShowFinishMarker([start, start]), isFalse);
      expect(RouteUtils.shouldShowFinishMarker([start, twoMetersAway]), isFalse);
      expect(
        RouteUtils.shouldShowFinishMarker([start, twoMetersAway, threeMetersAway]),
        isFalse,
      );
      expect(RouteUtils.shouldShowFinishMarker([start, tenMetersAway]), isTrue);
      // Loop run that ends back near start should still display the finish pin.
      expect(
        RouteUtils.shouldShowFinishMarker([start, fiftyMetersAway, twoMetersAway]),
        isTrue,
      );
    });
  });
}

void assertEquals(dynamic actual, dynamic expected) {
  expect(actual, expected);
}
