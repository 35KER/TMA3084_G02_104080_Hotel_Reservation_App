import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

import 'package:hotel_reservation_app/map_screen.dart';
import 'package:hotel_reservation_app/services/location_service.dart';
import 'package:hotel_reservation_app/services/geocode_service.dart';

// Fakes 
class FakeLocationService implements LocationService {
  final bool serviceEnabled;
  final LocationPermission permission;
  final Position? position;
  final Object? throwOnGetPosition;

  FakeLocationService({
    this.serviceEnabled = true,
    this.permission = LocationPermission.whileInUse,
    this.position,
    this.throwOnGetPosition,
  });

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async => permission;

  @override
  Future<Position> getCurrentPosition() async {
    if (throwOnGetPosition != null) throw throwOnGetPosition!;
    return position ??
        Position(
          latitude: 1.4683,
          longitude: 110.4291,
          timestamp: DateTime.now(),
          accuracy: 5,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        );
  }
}

class FakeGeocodeService implements GeocodeService {
  final GeoPoint? geocodeResult;
  final AddressResult? addressResult;
  final Object? throwOnGeocode;
  final Object? throwOnAddress;

  FakeGeocodeService({
    this.geocodeResult,
    this.addressResult,
    this.throwOnGeocode,
    this.throwOnAddress,
  });

  @override
  Future<GeoPoint?> getGeocode(String address) async {
    if (throwOnGeocode != null) throw throwOnGeocode!;
    return geocodeResult;
  }

  @override
  Future<AddressResult?> getAddress({
    required double lat,
    required double lng,
  }) async {
    if (throwOnAddress != null) throw throwOnAddress!;
    return addressResult ?? const AddressResult('Test Street, Kuching');
  }
}

// Helpers
void main() {
  late FakeFirebaseFirestore fakeFirestore;

  setUpAll(() async {
    dotenv.loadFromString(envString: 'MAPTILER_KEY=test-key');
  });

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
  });

  Future<void> loadMap(
    WidgetTester tester, {
    LocationService? location,
    GeocodeService? geocode,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MapScreen(
          firestore: fakeFirestore,
          locationService: location ?? FakeLocationService(),
          geocodeService: geocode ?? FakeGeocodeService(),
        ),
      ),
    );
    await tester.pump();
  }

  // Existing UI tests (M01–M11)
  group('Map Screen UI', () {
    testWidgets('M01 - Map screen loads successfully', (tester) async {
      await loadMap(tester);
      expect(find.text('Lab 08 - Map'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('M02 - Map action buttons are displayed', (tester) async {
      await loadMap(tester);
      expect(find.byTooltip('Search'), findsOneWidget);
      expect(find.byTooltip('Zoom in'), findsOneWidget);
      expect(find.byTooltip('Zoom out'), findsOneWidget);
      expect(find.byTooltip('Rotate 20° anticlockwise'), findsOneWidget);
      expect(find.byTooltip('Rotate 20° clockwise'), findsOneWidget);
      expect(find.byTooltip('Reset rotation'), findsOneWidget);
      expect(find.byTooltip('Locate me'), findsOneWidget);
      expect(find.byTooltip('Go to FCSIT'), findsOneWidget);
    });

    testWidgets('M03 - Search field accepts text', (tester) async {
      await loadMap(tester);
      await tester.enterText(find.byType(TextField), 'Kuching');
      expect(find.text('Kuching'), findsOneWidget);
    });

    testWidgets('M04 - Go to FCSIT displays message', (tester) async {
      await loadMap(tester);
      await tester.tap(find.byTooltip('Go to FCSIT'));
      await tester.pump();
      expect(find.text('Going back to FCSIT'), findsOneWidget);
    });

    testWidgets('M05 - Hotel markers show names from Firestore', (tester) async {
      await fakeFirestore.collection('hotels').add({
        'name': 'Hotel Amber',
        'latitude': 1.4672,
        'longitude': 110.4312,
      });
      await loadMap(tester);
      await tester.pump();
      expect(find.text('Hotel Amber'), findsOneWidget);
    });

    testWidgets('M06 - Hotel without coordinates is skipped', (tester) async {
      await fakeFirestore.collection('hotels').add({
        'name': 'No Position Hotel',
      });
      await loadMap(tester);
      await tester.pump();
      expect(find.text('No Position Hotel'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('M07 - Zoom and rotation buttons work', (tester) async {
      await loadMap(tester);
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
      await tester.tap(find.byTooltip('Zoom out'));
      await tester.pump();
      await tester.tap(find.byTooltip('Rotate 20° anticlockwise'));
      await tester.pump();
      await tester.tap(find.byTooltip('Rotate 20° clockwise'));
      await tester.pump();
      await tester.tap(find.byTooltip('Reset rotation'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('M08 - getHotelMarkers returns hotel markers', (tester) async {
      await fakeFirestore.collection('hotels').add({
        'name': 'Hotel Amber',
        'latitude': 1.4672,
        'longitude': 110.4312,
      });

      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: MapScreen(
            key: key,
            firestore: fakeFirestore,
            locationService: FakeLocationService(),
            geocodeService: FakeGeocodeService(),
          ),
        ),
      );
      await tester.pump();

      final state = key.currentState as dynamic;
      final markers = await state.getHotelMarkers();

      expect(markers.length, 1);
      expect(markers.first.point.latitude, 1.4672);
      expect(markers.first.point.longitude, 110.4312);
    });

    testWidgets('M09 - getHotelMarkers returns empty list when no hotels',
        (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: MapScreen(
            key: key,
            firestore: fakeFirestore,
            locationService: FakeLocationService(),
            geocodeService: FakeGeocodeService(),
          ),
        ),
      );
      await tester.pump();

      final state = key.currentState as dynamic;
      final markers = await state.getHotelMarkers();
      expect(markers, isEmpty);
    });

    testWidgets('M10 - getHotelMarkers returns multiple markers', (tester) async {
      await fakeFirestore.collection('hotels').add({
        'name': 'Hotel Amber',
        'latitude': 1.4672,
        'longitude': 110.4312,
      });
      await fakeFirestore.collection('hotels').add({
        'name': 'Hotel Blue',
        'latitude': 1.4680,
        'longitude': 110.4320,
      });

      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: MapScreen(
            key: key,
            firestore: fakeFirestore,
            locationService: FakeLocationService(),
            geocodeService: FakeGeocodeService(),
          ),
        ),
      );
      await tester.pump();

      final state = key.currentState as dynamic;
      final markers = await state.getHotelMarkers();
      expect(markers.length, 2);
    });

    testWidgets('M11 - Map loads when hotel collection is empty', (tester) async {
      await loadMap(tester);
      await tester.pump();
      expect(find.text('Lab 08 - Map'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  // Locating and searching for hotels (M12–M20)
  group('Locate me branches', () {
    testWidgets('M12 - Location services disabled', (tester) async {
      await loadMap(
        tester,
        location: FakeLocationService(serviceEnabled: false),
      );
      await tester.tap(find.byTooltip('Locate me'));
      await tester.pump();
      expect(find.text('Location services are disabled'), findsOneWidget);
    });

    testWidgets('M13 - Permission denied', (tester) async {
      await loadMap(
        tester,
        location: FakeLocationService(permission: LocationPermission.denied),
      );
      await tester.tap(find.byTooltip('Locate me'));
      await tester.pump();
      expect(find.text('Location permissions are denied'), findsOneWidget);
    });

    testWidgets('M14 - Permission denied forever', (tester) async {
      await loadMap(
        tester,
        location: FakeLocationService(
          permission: LocationPermission.deniedForever,
        ),
      );
      await tester.tap(find.byTooltip('Locate me'));
      await tester.pump();
      expect(find.textContaining('denied GPS access'), findsOneWidget);
    });

    testWidgets('M15 - Success shows nearest hotel', (tester) async {
      await fakeFirestore.collection('hotels').add({
        'name': 'Hotel Amber',
        'latitude': 1.4672,
        'longitude': 110.4312,
      });
      await fakeFirestore.collection('hotels').add({
        'name': 'Far Away Hotel',
        'latitude': 2.0,
        'longitude': 111.0,
      });

      await loadMap(
        tester,
        location: FakeLocationService(
          position: Position(
            latitude: 1.4680,
            longitude: 110.4300,
            timestamp: DateTime.now(),
            accuracy: 5,
            altitude: 0,
            altitudeAccuracy: 0,
            heading: 0,
            headingAccuracy: 0,
            speed: 0,
            speedAccuracy: 0,
          ),
        ),
        geocode: FakeGeocodeService(
          addressResult: const AddressResult('Near FCSIT, Kota Samarahan'),
        ),
      );

      await tester.tap(find.byTooltip('Locate me'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Nearest Hotel: Hotel Amber'), findsOneWidget);
    });

    testWidgets('M16 - No hotels with coordinates', (tester) async {
      await fakeFirestore.collection('hotels').add({'name': 'Broken'});

      await loadMap(tester, location: FakeLocationService());
      await tester.tap(find.byTooltip('Locate me'));
      await tester.pumpAndSettle();

      expect(find.textContaining('No hotels found'), findsOneWidget);
    });

    testWidgets('M17 - Error path', (tester) async {
      await loadMap(
        tester,
        location: FakeLocationService(
          throwOnGetPosition: Exception('GPS failed'),
        ),
      );
      await tester.tap(find.byTooltip('Locate me'));
      await tester.pump();
      expect(find.textContaining('Locate me error'), findsOneWidget);
    });
  });

  group('Search branches', () {
    testWidgets('M18 - Search success', (tester) async {
      await loadMap(
        tester,
        geocode: FakeGeocodeService(
          geocodeResult: const GeoPoint(1.55, 110.34),
          addressResult: const AddressResult('Kuching Waterfront'),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Kuching');
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Kuching Waterfront'), findsOneWidget);
    });

    testWidgets('M19 - Search not found', (tester) async {
      await loadMap(
        tester,
        geocode: FakeGeocodeService(geocodeResult: null),
      );

      await tester.enterText(find.byType(TextField), 'NowhereLand');
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();

      expect(find.text('NowhereLand is not found'), findsOneWidget);
    });

    testWidgets('M20 - Search error', (tester) async {
      await loadMap(
        tester,
        geocode: FakeGeocodeService(
          throwOnGeocode: Exception('Network down'),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Kuching');
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Search error'), findsOneWidget);
    });
  });
}