import 'dart:math';

import '../config/location_config.dart';

class PresensiService {
  /// Hitung jarak user ke sekolah (meter)
  double calculateDistance({
    required double userLat,
    required double userLng,
  }) {
    const double earthRadius = 6371000; // meter

    final dLat = _degToRad(userLat - SchoolLocationConfig.latitude);
    final dLng = _degToRad(userLng - SchoolLocationConfig.longitude);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(SchoolLocationConfig.latitude)) *
            cos(_degToRad(userLat)) *
            sin(dLng / 2) *
            sin(dLng / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  /// Validasi apakah masih dalam radius sekolah
  bool isWithinSchoolRadius(double distance) {
    return distance <= SchoolLocationConfig.radiusMeter;
  }

  double _degToRad(double deg) {
    return deg * pi / 180;
  }
}