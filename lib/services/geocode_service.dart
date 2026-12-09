import 'package:free_map/free_map.dart';

/// Simple result type so tests do not depend on free_map internals.
class GeoPoint {
  final double lat;
  final double lng;
  const GeoPoint(this.lat, this.lng);
}

class AddressResult {
  final String address;
  const AddressResult(this.address);
}

/// Abstraction for geocoding / reverse geocoding.
abstract class GeocodeService {
  Future<GeoPoint?> getGeocode(String address);
  Future<AddressResult?> getAddress({required double lat, required double lng});
}

/// Production implementation using free_map FmService.
class FmGeocodeService implements GeocodeService {
  @override
  Future<GeoPoint?> getGeocode(String address) async {
    final location = await FmService().getGeocode(address: address);
    if (location?.lat == null || location?.lng == null) return null;
    return GeoPoint(location!.lat, location.lng);
  }

  @override
  Future<AddressResult?> getAddress({
    required double lat,
    required double lng,
  }) async {
    final data = await FmService().getAddress(lat: lat, lng: lng);
    if (data?.address == null) return null;
    return AddressResult(data!.address);
  }
}