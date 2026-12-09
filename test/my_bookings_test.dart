import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';

import 'package:hotel_reservation_app/my_bookings_page.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late MockFirebaseAuth mockAuth;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();

    mockAuth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'user-1'),
    );
  });

  Future<void> addBooking() async {
    await fakeFirestore.collection('reservations').doc('booking-1').set({
      'uid': 'user-1',
      'guestName': 'John Doe',
      'roomType': 'Double Room',
      'guests': 2,
      'phone': '0123456789',
      'breakfast': true,
      'checkIn': Timestamp.fromDate(DateTime(2027, 1, 15)),
      'createdAt': Timestamp.fromDate(DateTime(2026, 12, 8)),
    });
  }

  Future<void> openBookings(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MyBookingsPage(
          auth: mockAuth,
          firestore: fakeFirestore,
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  group('My Bookings Screen Tests', () {
    testWidgets('B01 - Displays login message when user is not logged in',
        (tester) async {
      final loggedOutAuth = MockFirebaseAuth(signedIn: false);

      await tester.pumpWidget(
        MaterialApp(
          home: MyBookingsPage(
            auth: loggedOutAuth,
            firestore: fakeFirestore,
          ),
        ),
      );

      expect(
        find.text('Please log in to view your bookings.'),
        findsOneWidget,
      );
    });

    testWidgets('B02 - Displays message when there are no reservations',
        (tester) async {
      await openBookings(tester);

      expect(
        find.text('You have no reservations yet.'),
        findsOneWidget,
      );
    });

    testWidgets('B03 - Displays reservation details', (tester) async {
      await addBooking();
      await openBookings(tester);

      expect(find.text('Double Room'), findsOneWidget);
      expect(find.text('Guest: John Doe'), findsOneWidget);
      expect(find.text('Phone: 0123456789'), findsOneWidget);
      expect(find.text('Guests: 2'), findsOneWidget);
      expect(find.text('Breakfast: Yes'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('B04 - Opens edit reservation dialog', (tester) async {
      await addBooking();
      await openBookings(tester);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Reservation'), findsOneWidget);
      expect(find.text('Update your booking information.'), findsOneWidget);
      expect(find.text('Guest Information'), findsOneWidget);
      expect(find.text('Reservation Details'), findsOneWidget);
      expect(find.text('Additional Options'), findsOneWidget);

      expect(find.text('John Doe'), findsOneWidget);
      expect(find.text('0123456789'), findsOneWidget);
      expect(find.text('Save Changes'), findsOneWidget);
    });

    testWidgets('B05 - Cancels reservation deletion', (tester) async {
      await addBooking();
      await openBookings(tester);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Delete Reservation'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(
        await fakeFirestore
            .collection('reservations')
            .doc('booking-1')
            .get()
            .then((doc) => doc.exists),
        true,
      );
    });

    testWidgets('B06 - Deletes reservation after confirmation',
        (tester) async {
      await addBooking();
      await openBookings(tester);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      final deletedBooking = await fakeFirestore
          .collection('reservations')
          .doc('booking-1')
          .get();

      expect(deletedBooking.exists, false);

      expect(
        find.text('Reservation deleted successfully.'),
        findsOneWidget,
      );
    });
  });
}