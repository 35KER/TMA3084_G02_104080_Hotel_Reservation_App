import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hotel_reservation_app/map_screen.dart';

void main() {
  const permissionMessage =
      'Location permission is off. Turn it on in Settings to use Locate me.';

  setUpAll(() async {
    dotenv.loadFromString(envString: 'MAPTILER_KEY=test-key');
  });

  Future<void> pumpMap(
    WidgetTester tester,
    LocationPermission permission,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MapScreen(
          firestore: FakeFirebaseFirestore(),
          checkPermission: () async => permission,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows the message and settings button when denied', (
    tester,
  ) async {
    await pumpMap(tester, LocationPermission.denied);

    expect(find.text(permissionMessage), findsOneWidget);
    expect(find.text('Open settings'), findsOneWidget);
  });

  testWidgets('shows the message when permission is permanently denied', (
    tester,
  ) async {
    await pumpMap(tester, LocationPermission.deniedForever);

    expect(find.text(permissionMessage), findsOneWidget);
    expect(find.text('Open settings'), findsOneWidget);
  });

  testWidgets('hides the message when permission is granted', (tester) async {
    await pumpMap(tester, LocationPermission.whileInUse);

    expect(find.text(permissionMessage), findsNothing);
    expect(find.text('Open settings'), findsNothing);
  });

  testWidgets('hides the message after permission is granted in Settings', (
    tester,
  ) async {
    var permission = LocationPermission.denied;
    await tester.pumpWidget(
      MaterialApp(
        home: MapScreen(
          firestore: FakeFirebaseFirestore(),
          checkPermission: () async => permission,
        ),
      ),
    );
    await tester.pump();
    expect(find.text(permissionMessage), findsOneWidget);

    permission = LocationPermission.whileInUse;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(find.text(permissionMessage), findsNothing);
    expect(find.text('Open settings'), findsNothing);
  });
}
