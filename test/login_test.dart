import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';

import 'package:hotel_reservation_app/main.dart';

class FailingFirebaseAuth extends MockFirebaseAuth {
  String? errorCode;
  bool throwGenericError = false;

  FailingFirebaseAuth({this.errorCode, this.throwGenericError = false})
    : super(signedIn: false);

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (throwGenericError) throw Exception('Unexpected error');
    if (errorCode != null) {
      throw FirebaseAuthException(code: errorCode!, message: 'Auth failed');
    }
    return super.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (throwGenericError) throw Exception('Unexpected error');
    if (errorCode != null) {
      throw FirebaseAuthException(code: errorCode!, message: 'Auth failed');
    }
    return super.signInWithEmailAndPassword(email: email, password: password);
  }
}

void main() {
  Future<void> pumpLogin(WidgetTester tester, {FirebaseAuth? auth}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(auth: auth ?? MockFirebaseAuth(signedIn: false)),
        routes: {'/home': (_) => const Scaffold(body: Text('Home Screen'))},
      ),
    );
    await tester.pump();
  }

  Future<void> goToRegister(WidgetTester tester) async {
    await tester.tap(find.text('New user? Create an account'));
    await tester.pumpAndSettle();
  }

  // App Shell & Helpers
  group('App Shell & Helpers', () {
    testWidgets('A01 - HotelReservationApp renders LoginScreen by default', (
      tester,
    ) async {
      await tester.pumpWidget(const HotelReservationApp());
      await tester.pump();

      expect(find.text('Welcome to Hotel Reservation'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Login'), findsOneWidget);
    });

    testWidgets('A02 - showAppMessage displays floating SnackBar', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => showAppMessage(context, 'Booking saved!'),
                child: const Text('Show Message'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Message'));
      await tester.pump();

      expect(find.text('Booking saved!'), findsOneWidget);
      expect(find.text('CLOSE'), findsOneWidget);
    });
  });

  // UI presence and validation tests for LoginScreen and RegisterScreen
  group('Login Screen UI', () {
    testWidgets('L01 - Login screen displays correctly', (tester) async {
      await pumpLogin(tester);

      expect(find.text('Login'), findsWidgets);
      expect(find.text('Welcome to Hotel Reservation'), findsOneWidget);
      expect(find.text('New user? Create an account'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
    });

    testWidgets('L02 - Empty password shows validation message', (
      tester,
    ) async {
      await pumpLogin(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Login'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a password'), findsOneWidget);
    });

    testWidgets('L03 - User can switch to registration screen', (tester) async {
      await pumpLogin(tester);
      await goToRegister(tester);

      expect(find.text('Register'), findsWidgets);
      expect(find.text('Confirm Password'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(3));
    });

    testWidgets(
      'L04 - Empty registration password & confirm password validation',
      (tester) async {
        await pumpLogin(tester);
        await goToRegister(tester);

        await tester.tap(find.widgetWithText(FilledButton, 'Register'));
        await tester.pumpAndSettle();

        expect(find.text('Please enter a password'), findsOneWidget);
        expect(find.text('Please confirm your password'), findsOneWidget);
      },
    );
  });

  // Validation and error handling tests for LoginScreen and RegisterScreen

  group('Validation', () {
    testWidgets('L05 - Weak register password (< 6 chars)', (tester) async {
      await pumpLogin(tester);
      await goToRegister(tester);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'user@test.com');
      await tester.enterText(fields.at(1), '123');
      await tester.enterText(fields.at(2), '123');
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      expect(
        find.text('Password is too weak. Use at least 6 characters.'),
        findsOneWidget,
      );
    });

    testWidgets('L06 - Confirm password mismatch', (tester) async {
      await pumpLogin(tester);
      await goToRegister(tester);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'user@test.com');
      await tester.enterText(fields.at(1), 'secret1');
      await tester.enterText(fields.at(2), 'secret2');
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('L07 - Toggle back to login', (tester) async {
      await pumpLogin(tester);
      await goToRegister(tester);

      await tester.tap(find.text('Already have an account? Login'));
      await tester.pumpAndSettle();

      expect(find.text('Login'), findsWidgets);
      expect(find.byType(TextFormField), findsNWidgets(2));
    });
  });

  // Auth success paths (mock)
  group('Auth success', () {
    testWidgets('L08 - Register success navigates to home', (tester) async {
      final auth = MockFirebaseAuth(signedIn: false);

      await pumpLogin(tester, auth: auth);
      await goToRegister(tester);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'new@test.com');
      await tester.enterText(fields.at(1), 'password123');
      await tester.enterText(fields.at(2), 'password123');
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      expect(find.text('Home Screen'), findsOneWidget);
    });

    testWidgets('L09 - Login success navigates to home', (tester) async {
      final auth = MockFirebaseAuth(
        signedIn: false,
        mockUser: MockUser(email: 'user@test.com'),
      );

      await pumpLogin(tester, auth: auth);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'user@test.com');
      await tester.enterText(fields.at(1), 'password123');
      await tester.tap(find.widgetWithText(FilledButton, 'Login'));
      await tester.pumpAndSettle();

      expect(find.text('Home Screen'), findsOneWidget);
    });
  });

  // Auth error paths (mock)
  group('Auth errors', () {
    testWidgets('L10 - Register weak-password FirebaseAuthException', (
      tester,
    ) async {
      await pumpLogin(
        tester,
        auth: FailingFirebaseAuth(errorCode: 'weak-password'),
      );
      await goToRegister(tester);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'user@test.com');
      await tester.enterText(fields.at(1), 'password123');
      await tester.enterText(fields.at(2), 'password123');
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      expect(
        find.text('Password is too weak. Use at least 6 characters.'),
        findsOneWidget,
      );
    });

    testWidgets('L11 - Register email-already-in-use FirebaseAuthException', (
      tester,
    ) async {
      await pumpLogin(
        tester,
        auth: FailingFirebaseAuth(errorCode: 'email-already-in-use'),
      );
      await goToRegister(tester);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'taken@test.com');
      await tester.enterText(fields.at(1), 'password123');
      await tester.enterText(fields.at(2), 'password123');
      await tester.tap(find.widgetWithText(FilledButton, 'Register'));
      await tester.pumpAndSettle();

      expect(
        find.text('An account already exists for this email.'),
        findsOneWidget,
      );

      // Typing clears _emailError via onChanged
      await tester.enterText(fields.at(0), 'other@test.com');
      await tester.pump();
    });

    testWidgets(
      'L12 - Register invalid-email and fallback FirebaseAuthException',
      (tester) async {
        final auth = FailingFirebaseAuth(errorCode: 'invalid-email');
        await pumpLogin(tester, auth: auth);
        await goToRegister(tester);

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'user@test.com');
        await tester.enterText(fields.at(1), 'password123');
        await tester.enterText(fields.at(2), 'password123');
        await tester.tap(find.widgetWithText(FilledButton, 'Register'));
        await tester.pumpAndSettle();

        expect(find.text('Enter a valid email address'), findsOneWidget);

        // Fallback FirebaseAuthException branch
        auth.errorCode = 'network-request-failed';
        await tester.enterText(fields.at(0), 'user2@test.com');
        await tester.tap(find.widgetWithText(FilledButton, 'Register'));
        await tester.pumpAndSettle();

        // Generic exception branch
        auth.throwGenericError = true;
        await tester.tap(find.widgetWithText(FilledButton, 'Register'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'L13 - Login invalid-credential, fallback, and generic errors',
      (tester) async {
        final auth = FailingFirebaseAuth(errorCode: 'invalid-credential');
        await pumpLogin(tester, auth: auth);

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'user@test.com');
        await tester.enterText(fields.at(1), 'wrongpass');
        await tester.tap(find.widgetWithText(FilledButton, 'Login'));
        await tester.pumpAndSettle();

        expect(find.text('Email or password is incorrect.'), findsOneWidget);

        // Typing clears _passError via onChanged
        await tester.enterText(fields.at(1), 'anotherpass');
        await tester.pump();

        // Fallback FirebaseAuthException branch
        auth.errorCode = 'too-many-requests';
        await tester.tap(find.widgetWithText(FilledButton, 'Login'));
        await tester.pumpAndSettle();

        // Generic exception branch
        auth.throwGenericError = true;
        await tester.tap(find.widgetWithText(FilledButton, 'Login'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  });
}
