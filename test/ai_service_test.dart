import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai_service.dart';

void main() {
  group('AiException', () {
    test('stores and returns the error message', () {
      final exception = AiException('Network is down');

      expect(exception.message, 'Network is down');
      expect(exception.toString(), 'Network is down');
    });
  });

  group('RateLimitException', () {
    test('returns the rate limit message', () {
      final exception = RateLimitException();

      expect(exception.message, 'Too many requests. Wait and try again.');
      expect(exception.toString(), 'Too many requests. Wait and try again.');
    });

    test('is an AiException', () {
      final exception = RateLimitException();

      expect(exception, isA<AiException>());
    });
  });
}
