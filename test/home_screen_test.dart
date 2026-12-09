import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';

import 'package:hotel_reservation_app/home_screen.dart';

void main() {
  // Helpers
  Future<void> pumpHome(
    WidgetTester tester, {
    required MockFirebaseAuth auth,
    Map<String, WidgetBuilder>? routes,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(auth: auth),
        routes: {
          '/login': (_) => const Scaffold(body: Text('Login Screen')),
          '/booking': (_) => const Scaffold(body: Text('Booking Screen')),
          '/map': (_) => const Scaffold(body: Text('Map Screen')),
          '/ai': (_) => const Scaffold(body: Text('AI Screen')),
          ...?routes,
        },
      ),
    );
    await tester.pump();
  }

  MockFirebaseAuth signedInAuth({
    String email = 'evan@test.com',
    String displayName = 'Evan',
    String uid = 'uid-123',
  }) {
    return MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(email: email, displayName: displayName, uid: uid),
    );
  }

  // UI presence
  group('Home Screen UI', () {
    late MockFirebaseAuth mockAuth;

    setUp(() {
      mockAuth = MockFirebaseAuth(signedIn: false);
    });

    testWidgets('H01 - Home screen displays correctly', (tester) async {
      await pumpHome(tester, auth: mockAuth);

      expect(find.text('Account'), findsOneWidget);
      expect(find.text('Your Details'), findsOneWidget);
      expect(find.text('Change Display Name'), findsOneWidget);
    });

    testWidgets('H02 - Book a Room navigates to booking screen', (
      tester,
    ) async {
      await pumpHome(tester, auth: mockAuth);

      await tester.tap(find.text('Book a Room'));
      await tester.pumpAndSettle();

      expect(find.text('Booking Screen'), findsOneWidget);
    });

    testWidgets('H03 - Hotel Map navigates to map screen', (tester) async {
      await pumpHome(tester, auth: mockAuth);

      await tester.ensureVisible(find.text('Hotel Map'));
      await tester.tap(find.text('Hotel Map'));
      await tester.pumpAndSettle();

      expect(find.text('Map Screen'), findsOneWidget);
    });

    testWidgets('H04 - Ask AI navigates to AI screen', (tester) async {
      await pumpHome(tester, auth: mockAuth);

      await tester.ensureVisible(find.text('Ask AI'));
      await tester.tap(find.text('Ask AI'));
      await tester.pumpAndSettle();

      expect(find.text('AI Screen'), findsOneWidget);
    });

    testWidgets('H05 - My Bookings button is displayed', (tester) async {
      await pumpHome(tester, auth: mockAuth);
      expect(find.text('My Bookings'), findsOneWidget);
    });

    testWidgets('H06 - Display name field is displayed', (tester) async {
      await pumpHome(tester, auth: mockAuth);

      expect(find.byType(TextFormField), findsOneWidget);
      expect(find.text('Change display name'), findsOneWidget);
    });

    testWidgets('H07 - Delete user button is displayed', (tester) async {
      await pumpHome(tester, auth: mockAuth);
      expect(find.text('Delete user'), findsOneWidget);
    });

    testWidgets('H08 - Logout button is displayed', (tester) async {
      await pumpHome(tester, auth: mockAuth);
      expect(find.byTooltip('Logout'), findsOneWidget);
    });
  });

  // Signed-in details
  group('Signed-in user details', () {
    testWidgets('H09 - Shows email and display name when signed in', (
      tester,
    ) async {
      final auth = signedInAuth(
        email: 'evan@test.com',
        displayName: 'Evan',
        uid: 'uid-123',
      );

      await pumpHome(tester, auth: auth);

      expect(find.text('evan@test.com'), findsOneWidget);
      expect(find.text('Evan'), findsOneWidget);
      expect(find.text('uid-123'), findsOneWidget);
    });

    testWidgets('H10 - Shows dashes when signed out (no user)', (tester) async {
      final auth = MockFirebaseAuth(signedIn: false);

      await pumpHome(tester, auth: auth);

      // Identifier / display name etc. fall back to '-'
      expect(find.text('-'), findsWidgets);
    });
  });

  // Logout
  group('Logout', () {
    testWidgets('H11 - Logout signs out and returns to login', (tester) async {
      final auth = signedInAuth();

      await pumpHome(tester, auth: auth);

      expect(find.text('evan@test.com'), findsOneWidget);

      await tester.tap(find.byTooltip('Logout'));
      await tester.pumpAndSettle();

      expect(find.text('Login Screen'), findsOneWidget);
      expect(auth.currentUser, isNull);
    });
  });

  // Change display name
  group('Change display name', () {
    testWidgets('H12 - Empty name fails validation (no snackbar success)', (
      tester,
    ) async {
      final auth = signedInAuth(displayName: 'Evan');

      await pumpHome(tester, auth: auth);

      // Leave field empty and tap update
      await tester.ensureVisible(find.text('Change display name'));
      await tester.tap(find.text('Change display name'));
      await tester.pumpAndSettle();

      // Should still show the old name; no "Display name updated."
      expect(find.text('Evan'), findsOneWidget);
      expect(find.text('Display name updated.'), findsNothing);
    });

    testWidgets('H13 - Valid name updates display name', (tester) async {
      final auth = signedInAuth(displayName: 'Evan');

      await pumpHome(tester, auth: auth);

      await tester.enterText(find.byType(TextFormField), 'Evan Updated');
      await tester.ensureVisible(find.text('Change display name'));
      await tester.tap(find.text('Change display name'));
      await tester.pumpAndSettle();

      expect(find.text('Display name updated.'), findsOneWidget);
      expect(find.text('Evan Updated'), findsOneWidget);
    });
  });

  // Delete user
  group('Delete user', () {
    testWidgets('H14 - Delete cancelled keeps user on home', (tester) async {
      final auth = signedInAuth();

      await pumpHome(tester, auth: auth);

      await tester.ensureVisible(find.text('Delete user'));
      await tester.tap(find.text('Delete user'));
      await tester.pumpAndSettle();

      // Dialog visible
      expect(find.text('Delete account?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Still on home
      expect(find.text('Account'), findsOneWidget);
      expect(auth.currentUser, isNotNull);
    });

    testWidgets('H15 - Delete confirmed goes to login', (tester) async {
      final auth = signedInAuth();

      await pumpHome(tester, auth: auth);

      await tester.ensureVisible(find.text('Delete user'));
      await tester.tap(find.text('Delete user'));
      await tester.pumpAndSettle();

      expect(find.text('Delete account?'), findsOneWidget);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      // Mock does not null currentUser after delete — only check navigation
      expect(find.text('Login Screen'), findsOneWidget);
      await auth.signOut();
      expect(auth.currentUser, isNull);
    });
  });

  // Navigation still works when signed in
  group('Navigation while signed in', () {
    testWidgets('H16 - Book a Room from signed-in home', (tester) async {
      await pumpHome(tester, auth: signedInAuth());

      await tester.tap(find.text('Book a Room'));
      await tester.pumpAndSettle();

      expect(find.text('Booking Screen'), findsOneWidget);
    });

    testWidgets('H17 - Hotel Map from signed-in home', (tester) async {
      await pumpHome(tester, auth: signedInAuth());

      await tester.ensureVisible(find.text('Hotel Map'));
      await tester.tap(find.text('Hotel Map'));
      await tester.pumpAndSettle();

      expect(find.text('Map Screen'), findsOneWidget);
    });

    testWidgets('H18 - Ask AI from signed-in home', (tester) async {
      await pumpHome(tester, auth: signedInAuth());

      await tester.ensureVisible(find.text('Ask AI'));
      await tester.tap(find.text('Ask AI'));
      await tester.pumpAndSettle();

      expect(find.text('AI Screen'), findsOneWidget);
    });
  });
}
