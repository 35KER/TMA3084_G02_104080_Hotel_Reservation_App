import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/validators.dart';

void main() {
  group('validateName', () {
    test('rejects null', () {
      expect(validateName(null), 'Please enter your name');
    });

    test('rejects an empty or blank name', () {
      expect(validateName(''), 'Please enter your name');
      expect(validateName('   '), 'Please enter your name');
    });

    test('rejects a name with fewer than 3 characters', () {
      expect(validateName('Al'), 'Name must have at least 3 characters');
    });

    test('accepts a name with 3 or more characters', () {
      expect(validateName('Ali'), isNull);
      expect(validateName('  Siti Aminah  '), isNull);
    });
  });

  // ---------- NEW TESTS (11) ----------

  group('validatePhone', () {
    test('rejects null, empty or blank phone number', () {
      expect(validatePhone(null), 'Please enter your phone number');
      expect(validatePhone(''), 'Please enter your phone number');
      expect(validatePhone('   '), 'Please enter your phone number');
    });

    test('rejects fewer than 10 or more than 11 digits', () {
      expect(validatePhone('012345678'), 'Use 10 or 11 digits, numbers only');
      expect(
        validatePhone('012345678901'),
        'Use 10 or 11 digits, numbers only',
      );
    });

    test('rejects letters, symbols and spaces inside the number', () {
      expect(validatePhone('0123abc789'), 'Use 10 or 11 digits, numbers only');
      expect(validatePhone('012-3456789'), 'Use 10 or 11 digits, numbers only');
      expect(validatePhone('0123 456789'), 'Use 10 or 11 digits, numbers only');
    });

    test('accepts 10 or 11 digits and ignores surrounding spaces', () {
      expect(validatePhone('0123456789'), isNull);
      expect(validatePhone('01234567890'), isNull);
      expect(validatePhone('  0123456789  '), isNull);
    });
  });

  group('validateEmail', () {
    test('rejects null, empty or blank email', () {
      expect(validateEmail(null), 'Please enter your email');
      expect(validateEmail(''), 'Please enter your email');
      expect(validateEmail('   '), 'Please enter your email');
    });

    test('rejects emails with a missing @, a missing dot or spaces', () {
      expect(validateEmail('ali.example.com'), 'Enter a valid email address');
      expect(validateEmail('ali@example'), 'Enter a valid email address');
      expect(validateEmail('ali @example.com'), 'Enter a valid email address');
    });

    test('accepts a valid email and ignores surrounding spaces', () {
      expect(validateEmail('ali@example.com'), isNull);
      expect(validateEmail('  siti.aminah@unimas.my  '), isNull);
    });
  });

  group('validateCheckIn', () {
    test('rejects a missing check-in date', () {
      expect(validateCheckIn(null), 'Choose a check-in date');
    });

    test('accepts a chosen check-in date', () {
      expect(validateCheckIn(DateTime(2026, 12, 25)), isNull);
    });
  });

  group('validateAgreement', () {
    test('rejects when the hotel policy is not accepted', () {
      expect(validateAgreement(false), 'Please accept the hotel policy');
    });

    test('accepts when the hotel policy is accepted', () {
      expect(validateAgreement(true), isNull);
    });
  });
}
