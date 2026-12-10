import 'package:flutter/material.dart';
import 'package:free_map/free_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'services/location_service.dart';
import 'services/geocode_service.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(home: MapScreen());
}

class MapScreen extends StatefulWidget {
  final FirebaseFirestore? firestore;
  final LocationService? locationService;
  final GeocodeService? geocodeService;
  final Future<LocationPermission> Function() checkPermission;

  const MapScreen({
    super.key,
    this.firestore,
    this.locationService,
    this.geocodeService,
    this.checkPermission = Geolocator.checkPermission,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with WidgetsBindingObserver {
  FirebaseFirestore get _firestore =>
      widget.firestore ?? FirebaseFirestore.instance;

  late final LocationService _location;
  late final GeocodeService _geocode;

  late final MapController _map;
  bool isSearching = false;
  bool _locationPermissionOff = false;
  LatLng? currentLocation;
  late TextEditingController _search;

  final LatLng fcsitCoords = const LatLng(
    1.4682883037428034,
    110.42905278648189,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _map = MapController();
    _search = TextEditingController();
    _location = widget.locationService ?? GeolocatorLocationService();
    _geocode = widget.geocodeService ?? FmGeocodeService();
    _refreshLocationPermission();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshLocationPermission();
    }
  }

  Future<void> _refreshLocationPermission() async {
    try {
      final permission = await widget.checkPermission();
      if (!mounted) return;
      setState(() {
        _locationPermissionOff =
            permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever;
      });
    } catch (_) {
      // Permission status could not be read; leave the banner hidden.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _map.dispose();
    _search.dispose();
    super.dispose();
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Search
  Future<void> _searchLocation(BuildContext context) async {
    if (isSearching) return;

    final searchedLocation = _search.text.trim();
    if (searchedLocation.isEmpty) return;

    _search.clear();
    _showSnackBar(context, 'Searching for $searchedLocation...');
    setState(() => isSearching = true);

    try {
      final location = await _geocode.getGeocode(searchedLocation);

      if (location != null) {
        final positionData = await _geocode.getAddress(
          lat: location.lat,
          lng: location.lng,
        );

        if (context.mounted) {
          final locationName = positionData?.address ?? '';
          _showSnackBar(
            context,
            '$locationName (${location.lat}, ${location.lng})',
          );
        }

        _map.move(LatLng(location.lat, location.lng), 16);
      } else {
        if (context.mounted) {
          _showSnackBar(context, '$searchedLocation is not found');
        }
      }
    } catch (e) {
      if (context.mounted) {
        _showSnackBar(context, 'Search error: $e');
      }
    } finally {
      if (mounted) setState(() => isSearching = false);
    }
  }

  // Hotel markers (used by tests)
  Future<List<Marker>> getHotelMarkers() async {
    final snapshot = await _firestore.collection('hotels').get();

    return snapshot.docs
        .where(
          (doc) =>
              doc.data()['latitude'] is num && doc.data()['longitude'] is num,
        )
        .map((doc) {
          final data = doc.data();
          return Marker(
            point: LatLng(
              (data['latitude'] as num).toDouble(),
              (data['longitude'] as num).toDouble(),
            ),
            width: 40,
            height: 40,
            child: const Icon(Icons.location_on, color: Colors.red, size: 40),
          );
        })
        .toList();
  }

  // Nearest hotel
  Future<String> _findNearestHotel() async {
    final snapshot = await _firestore.collection('hotels').get();

    if (snapshot.docs.isEmpty) return 'No hotels found';
    if (currentLocation == null) return 'No hotels found';

    String nearestHotel = '';
    double shortestDistance = double.infinity;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      if (data['latitude'] is! num || data['longitude'] is! num) continue;

      final latitude = (data['latitude'] as num).toDouble();
      final longitude = (data['longitude'] as num).toDouble();

      final distance = Geolocator.distanceBetween(
        currentLocation!.latitude,
        currentLocation!.longitude,
        latitude,
        longitude,
      );

      if (distance < shortestDistance) {
        shortestDistance = distance;
        nearestHotel = data['name'] as String? ?? 'Hotel';
      }
    }

    if (shortestDistance == double.infinity) return 'No hotels found';

    final distanceText = shortestDistance >= 1000
        ? '${(shortestDistance / 1000).toStringAsFixed(2)} km'
        : '${shortestDistance.toStringAsFixed(0)} m';

    return 'Nearest Hotel: $nearestHotel ($distanceText away)';
  }

  // Locate me
  Future<void> _locateMe(BuildContext context) async {
    if (isSearching) return;
    setState(() => isSearching = true);

    try {
      final serviceEnabled = await _location.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (context.mounted) {
          _showSnackBar(context, 'Location services are disabled');
        }
        return;
      }

      var permission = await _location.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _location.requestPermission();
        if (permission == LocationPermission.denied) {
          if (context.mounted) {
            _showSnackBar(context, 'Location permissions are denied');
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (context.mounted) {
          _showSnackBar(
            context,
            'Bro denied GPS access twice, better change it from Settings later, or 😛',
          );
        }
        return;
      }

      if (context.mounted) {
        _showSnackBar(context, 'Locating you...');
      }

      final position = await _location.getCurrentPosition();
      setState(() {
        currentLocation = LatLng(position.latitude, position.longitude);
      });

      final positionData = await _geocode.getAddress(
        lat: position.latitude,
        lng: position.longitude,
      );

      _map.move(LatLng(position.latitude, position.longitude), 16);

      if (!context.mounted) return;

      final locationName = positionData?.address.split(',').first.trim() ?? '';
      final nearestHotelMessage = await _findNearestHotel();

      if (!context.mounted) return;

      _showSnackBar(
        context,
        'You are now at $locationName 😈\n$nearestHotelMessage',
      );
    } catch (error) {
      if (context.mounted) {
        _showSnackBar(context, 'Locate me error: $error');
      }
    } finally {
      if (mounted) setState(() => isSearching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mapTilerKey = dotenv.get('MAPTILER_KEY');
    final mapTilerUrl =
        'https://api.maptiler.com/maps/openstreetmap/{z}/{x}/{y}.jpg?key=$mapTilerKey';

    return Scaffold(
      appBar: AppBar(title: const Text('Lab 08 - Map')),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: fcsitCoords,
              initialZoom: 15,
              minZoom: 14,
              maxZoom: 17.5,
            ),
            children: [
              TileLayer(
                urlTemplate: mapTilerUrl,
                userAgentPackageName: 'dev.fleaflet.flutter_map.example',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: fcsitCoords,
                    width: 80,
                    height: 80,
                    child: const Column(
                      children: [
                        Icon(Icons.location_pin, color: Colors.red),
                        Text('FCSIT'),
                      ],
                    ),
                  ),
                ],
                rotate: true,
              ),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _firestore.collection('hotels').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const MarkerLayer(markers: []);
                  }

                  final hotelMarkers = snapshot.data!.docs
                      .where(
                        (doc) =>
                            doc.data()['latitude'] is num &&
                            doc.data()['longitude'] is num,
                      )
                      .map((doc) {
                        final data = doc.data();
                        return Marker(
                          point: LatLng(
                            (data['latitude'] as num).toDouble(),
                            (data['longitude'] as num).toDouble(),
                          ),
                          width: 110,
                          height: 55,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_on,
                                color: Theme.of(context).colorScheme.primary,
                                size: 26,
                              ),
                              Text(
                                data['name'] as String? ?? 'Hotel',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        );
                      })
                      .toList();

                  return MarkerLayer(markers: hotelMarkers, rotate: true);
                },
              ),
              if (currentLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: currentLocation!,
                      width: 30,
                      height: 30,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.blue,
                        size: 25,
                      ),
                    ),
                  ],
                  rotate: true,
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_locationPermissionOff)
                Material(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Location permission is off. Turn it on in Settings to use Locate me.',
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Geolocator.openAppSettings();
                          },
                          child: const Text('Open settings'),
                        ),
                      ],
                    ),
                  ),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: TextField(
                  controller: _search,
                  onTapOutside: (_) {
                    FocusManager.instance.primaryFocus?.unfocus();
                  },
                  onSubmitted: (_) => _searchLocation(context),
                ),
                leading: const SizedBox(width: 10),
                trailing: IconButton(
                  tooltip: 'Search',
                  icon: const Icon(Icons.search),
                  onPressed: () => _searchLocation(context),
                ),
              ),
              IconButton(
                tooltip: 'Zoom in',
                icon: const Icon(Icons.zoom_in_map),
                onPressed: () {
                  _map.move(_map.camera.center, _map.camera.zoom + 0.5);
                },
              ),
              IconButton(
                tooltip: 'Zoom out',
                icon: const Icon(Icons.zoom_out_map),
                onPressed: () {
                  _map.move(_map.camera.center, _map.camera.zoom - 0.5);
                },
              ),
              IconButton(
                tooltip: 'Rotate 20° anticlockwise',
                icon: const Icon(Icons.rotate_left),
                onPressed: () => _map.rotate(_map.camera.rotation + 20.0),
              ),
              IconButton(
                tooltip: 'Rotate 20° clockwise',
                icon: const Icon(Icons.rotate_right),
                onPressed: () => _map.rotate(_map.camera.rotation - 20.0),
              ),
              IconButton(
                tooltip: 'Reset rotation',
                icon: const Icon(Icons.north),
                onPressed: () => _map.rotate(0),
              ),
              IconButton(
                tooltip: 'Locate me',
                icon: const Icon(Icons.location_searching),
                onPressed: () => _locateMe(context),
              ),
              IconButton(
                tooltip: 'Go to FCSIT',
                icon: const Icon(Icons.school),
                onPressed: () {
                  _map.move(fcsitCoords, 15);
                  _showSnackBar(context, 'Going back to FCSIT');
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
