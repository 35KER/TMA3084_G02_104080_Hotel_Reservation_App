import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hotel_reservation_app/booking_form_page.dart';

Future<void> openForm(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const MaterialApp(home: BookingFormPage()));
  await tester.pumpAndSettle();
}

void main() {
  group('REQ-12: Booking Form Validation', () {
    // AC1: Empty form validation
    testWidgets(
      'AC1 - Shows errors when Reserve is tapped with empty fields',
      (WidgetTester tester) async {
        await openForm(tester);

        await tester.tap(find.text('Reserve'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter your name'), findsOneWidget);
        expect(find.text('Please enter your phone number'), findsOneWidget);
        expect(find.text('Choose a check-in date'), findsOneWidget);
        expect(find.text('Please accept the hotel policy'), findsOneWidget);
      },
    );

    // AC2: Invalid phone number
    testWidgets(
      'AC2 - Shows an error when phone number has fewer than 10 digits',
      (WidgetTester tester) async {
        await openForm(tester);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Guest name'),
          'John Smith',
        );

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Phone number'),
          '123456789',
        );

        await tester.tap(find.text('Reserve'));
        await tester.pumpAndSettle();

        expect(
          find.text('Use 10 or 11 digits, numbers only'),
          findsOneWidget,
        );
      },
    );

    // AC3: Invalid guest name
    testWidgets(
      'AC3 - Shows an error when name has fewer than 3 characters',
      (WidgetTester tester) async {
        await openForm(tester);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Guest name'),
          'Jo',
        );

        await tester.tap(find.text('Reserve'));
        await tester.pumpAndSettle();

        expect(
          find.text('Name must have at least 3 characters'),
          findsOneWidget,
        );
      },
    );

    // AC4: Successful reservation
    testWidgets(
      'AC4 - Opens Choose Your Room screen with valid details',
      (WidgetTester tester) async {
        await openForm(tester);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Guest name'),
          'John Smith',
        );

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Phone number'),
          '0123456789',
        );

        await tester.tap(find.text('Choose check-in date'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('I accept the hotel policy'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Reserve'));
        await tester.pumpAndSettle();

        expect(find.text('Choose Your Room'), findsOneWidget);
      },
    );

    // AC5: Error disappears after correcting name
    testWidgets(
      'AC5 - Removes name error after entering a valid name',
      (WidgetTester tester) async {
        await openForm(tester);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Guest name'),
          'Jo',
        );

        await tester.tap(find.text('Reserve'));
        await tester.pumpAndSettle();

        expect(
          find.text('Name must have at least 3 characters'),
          findsOneWidget,
        );

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Guest name'),
          'John Smith',
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Name must have at least 3 characters'),
          findsNothing,
        );
      },
    );
  });
}