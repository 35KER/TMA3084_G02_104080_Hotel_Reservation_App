import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:hotel_reservation_app/main.dart';
import 'package:hotel_reservation_app/home_screen.dart';
import 'package:hotel_reservation_app/firebase_options.dart';

// Wait until a widget appears
Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
}) async {
  final end = DateTime.now().add(timeout);

  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 200));

    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }

  throw Exception('Timed out waiting for $finder');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('user opens the hotel map and returns to FCSIT', (tester) async {
    // Initialize environment
    await dotenv.load();

    // Read test account details from .env
    final testEmail = dotenv.get('TEST_EMAIL');
    final testPassword = dotenv.get('TEST_PASSWORD');

    expect(testEmail, isNotEmpty, reason: 'TEST_EMAIL is missing from .env.');
    expect(
      testPassword,
      isNotEmpty,
      reason: 'TEST_PASSWORD is missing from .env.',
    );

    // Initialize Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    await FirebaseAppCheck.instance.activate(
      providerAndroid: const AndroidDebugProvider(),
    );

    // Launch application
    await tester.pumpWidget(const HotelReservationApp());
    await tester.pumpAndSettle();

    // Login
    await tester.enterText(find.byType(TextFormField).at(0), testEmail);

    await tester.enterText(find.byType(TextFormField).at(1), testPassword);

    await tester.tap(find.widgetWithText(FilledButton, 'Login'));

    // Wait for successful login
    await pumpUntilFound(tester, find.text('Account'));
    await tester.pumpAndSettle();

    // Wait for Home Screen
    await pumpUntilFound(tester, find.byType(HomeScreen));
    await tester.pumpAndSettle();

    // Verify Home Screen
    expect(find.text('Account'), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);

    // Open Hotel Map
    final hotelMapButton = find.widgetWithText(OutlinedButton, 'Hotel Map');

    expect(hotelMapButton, findsOneWidget);

    await tester.ensureVisible(hotelMapButton);
    await tester.pumpAndSettle();

    await tester.tap(hotelMapButton);
    await tester.pumpAndSettle();

    // Verify map screen
    expect(find.byTooltip('Go to FCSIT'), findsOneWidget);

    // Return to FCSIT
    await tester.tap(find.byTooltip('Go to FCSIT'));
    await tester.pumpAndSettle();

    // Verify confirmation message
    expect(find.text('Going back to FCSIT'), findsOneWidget);
  });
}
