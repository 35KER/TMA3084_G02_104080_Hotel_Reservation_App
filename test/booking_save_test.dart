import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/booking_form_page.dart';

// These tests pass a fake save, so there is no Firebase and no internet.

Future<void> openFormWith(WidgetTester tester, SaveReservation save) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(home: BookingFormPage(saveReservation: save)),
  );
  await tester.pumpAndSettle();
}

// Fills in valid details and taps Reserve.
Future<void> reserveWithValidDetails(WidgetTester tester) async {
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
}

void main() {
  group('Reservation save', () {
    testWidgets('sends the guest details to the save step', (tester) async {
      Map<String, dynamic>? saved;
      await openFormWith(tester, (reservation) async {
        saved = reservation;
      });

      await reserveWithValidDetails(tester);

      expect(saved, isNotNull);
      expect(saved!['guestName'], 'John Smith');
      expect(saved!['phone'], '0123456789');
      expect(saved!['guests'], 2);
      expect(saved!['roomType'], 'Double Room');
      expect(saved!['breakfast'], false);
      expect(saved!['policyAccepted'], true);
      expect(saved!['checkIn'], isA<Timestamp>());
      expect(find.text('Choose Your Room'), findsOneWidget);
    });

    testWidgets('shows an error and stays on the form when saving fails', (
      tester,
    ) async {
      await openFormWith(tester, (reservation) async {
        throw Exception('network down');
      });

      await reserveWithValidDetails(tester);

      expect(find.textContaining('Failed to save reservation'), findsOneWidget);
      expect(find.text('Choose Your Room'), findsNothing);
    });

    testWidgets('asks the user to log in when nobody is signed in', (
      tester,
    ) async {
      await openFormWith(tester, (reservation) async {
        throw const NotLoggedInException();
      });

      await reserveWithValidDetails(tester);

      expect(
        find.text('Please log in before making a reservation.'),
        findsOneWidget,
      );
      expect(find.text('Choose Your Room'), findsNothing);
    });

    testWidgets('does not save when the form is invalid', (tester) async {
      var saveCalled = false;
      await openFormWith(tester, (reservation) async {
        saveCalled = true;
      });

      await tester.tap(find.text('Reserve'));
      await tester.pumpAndSettle();

      expect(saveCalled, isFalse);
      expect(find.text('Please enter your name'), findsOneWidget);
    });
  });
}
