import 'dart:async';

import 'package:geolocator/geolocator.dart';

enum LocationRecovery { none, locationSettings, appSettings }

class PickupLocationException implements Exception {
  const PickupLocationException(this.message,
      [this.recovery = LocationRecovery.none]);
  final String message;
  final LocationRecovery recovery;
}

/// One foreground fix; no location stream or background tracking.
class PickupLocationService {
  Future<Position> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const PickupLocationException(
          'Turn on location and try again.',
          LocationRecovery.locationSettings,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        throw const PickupLocationException(
          'Location is blocked. Allow it in settings, or choose a pickup point manually.',
          LocationRecovery.appSettings,
        );
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        throw const PickupLocationException(
          'Location not allowed. Choose a point from the list.',
        );
      }

      // Android approximate/coarse permission is also accepted.
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } on PickupLocationException {
      rethrow;
    } on TimeoutException {
      throw const PickupLocationException(
        'No location fix yet. Try again or choose a point manually.',
      );
    } on LocationServiceDisabledException {
      throw const PickupLocationException(
        'Turn on location and try again.',
        LocationRecovery.locationSettings,
      );
    } catch (_) {
      throw const PickupLocationException(
        'Could not get your location. Choose a point manually or retry.',
      );
    }
  }

  Future<bool> openSettings(LocationRecovery recovery) async {
    try {
      switch (recovery) {
        case LocationRecovery.locationSettings:
          return await Geolocator.openLocationSettings();
        case LocationRecovery.appSettings:
          return await Geolocator.openAppSettings();
        case LocationRecovery.none:
          return false;
      }
    } catch (_) {
      return false;
    }
  }
}
