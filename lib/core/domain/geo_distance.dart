/// Pure Dart Haversine geodesic distance, compass bearing, and nearest-facility
/// ranking utilities for Smart Inventory's Location-Aware GPS Map feature.
library;

import 'dart:math' as math;

import '../../models/domain_entities.dart';

class FacilityProximity {
  final StorageLocationItem location;
  final WarehouseItem? warehouse;
  final double distanceKm;
  final double bearingDegrees;
  final String compassDirection;
  final int skuRowCount;

  const FacilityProximity({
    required this.location,
    required this.warehouse,
    required this.distanceKm,
    required this.bearingDegrees,
    required this.compassDirection,
    required this.skuRowCount,
  });

  String get formattedDistance => GeoDistance.formatDistance(distanceKm);
}

abstract class GeoDistance {
  static const double _earthRadiusKm = 6371.0088;

  /// Great-circle distance in kilometers using the Haversine formula.
  static double haversineKm({
    required double lat1,
    required double lng1,
    required double lat2,
    required double lng2,
  }) {
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final rLat1 = _toRadians(lat1);
    final rLat2 = _toRadians(lat2);

    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rLat1) * math.cos(rLat2) * math.pow(math.sin(dLng / 2), 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  /// Initial forward azimuth bearing in degrees `[0, 360)`.
  static double bearingDegrees({
    required double lat1,
    required double lng1,
    required double lat2,
    required double lng2,
  }) {
    final rLat1 = _toRadians(lat1);
    final rLat2 = _toRadians(lat2);
    final dLng = _toRadians(lng2 - lng1);
    final y = math.sin(dLng) * math.cos(rLat2);
    final x =
        math.cos(rLat1) * math.sin(rLat2) -
        math.sin(rLat1) * math.cos(rLat2) * math.cos(dLng);
    final deg = (math.atan2(y, x) * 180.0 / math.pi + 360.0) % 360.0;
    return deg;
  }

  /// 8-point cardinal/intercardinal compass label (`N`, `NE`, ..., `NW`).
  static String compassDirection(double degrees) {
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final index = ((degrees + 22.5) % 360.0) ~/ 45.0;
    return dirs[index % 8];
  }

  /// Formats distance cleanly in meters (`< 1 km`) or kilometers (`>= 1 km`).
  static String formatDistance(double km) {
    if (km < 1.0) {
      return '${(km * 1000).round()} m';
    }
    if (km < 100.0) {
      return '${km.toStringAsFixed(2)} km';
    }
    return '${km.toStringAsFixed(1)} km';
  }

  /// Ranks all geolocated [StorageLocationItem] facilities closest-first.
  static List<FacilityProximity> rankNearestFacilities({
    required double userLat,
    required double userLng,
    required List<StorageLocationItem> locations,
    required List<WarehouseItem> warehouses,
    required List<InventoryBalanceItem> balances,
  }) {
    final whMap = {for (final w in warehouses) w.id: w};
    final ranked = <FacilityProximity>[];

    for (final loc in locations) {
      final lat = loc.latitude;
      final lng = loc.longitude;
      if (lat == null || lng == null) continue;
      final dist = haversineKm(
        lat1: userLat,
        lng1: userLng,
        lat2: lat,
        lng2: lng,
      );
      final bearing = bearingDegrees(
        lat1: userLat,
        lng1: userLng,
        lat2: lat,
        lng2: lng,
      );
      final skuRows = balances
          .where((b) => b.locationId == loc.id && b.quantityScaled > 0)
          .length;
      ranked.add(
        FacilityProximity(
          location: loc,
          warehouse: whMap[loc.warehouseId],
          distanceKm: dist,
          bearingDegrees: bearing,
          compassDirection: compassDirection(bearing),
          skuRowCount: skuRows,
        ),
      );
    }

    ranked.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return ranked;
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180.0;
}
