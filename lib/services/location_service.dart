import 'package:geolocator/geolocator.dart';

/// Abstraction so MapScreen can be tested without a real GPS device.
abstract class LocationService {
  Future<bool> isLocationServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<Position> getCurrentPosition();
}

/// Production implementation that talks to the real Geolocator plugin.
class GeolocatorLocationService implements LocationService {
  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() =>
      Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  @override
  Future<Position> getCurrentPosition() =>
      Geolocator.getCurrentPosition();
}