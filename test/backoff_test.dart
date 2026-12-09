import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai_service.dart';
import 'package:hotel_reservation_app/with_backoff.dart';

void main() {
  group('withBackoff', () {
    test('returns result when task succeeds immediately', () async {
      final result = await withBackoff(
        () async => 'Success',
      );

      expect(result, 'Success');
    });

    test('retries after RateLimitException and succeeds', () async {
      var calls = 0;

      final result = await withBackoff(
        () async {
          calls++;

          if (calls == 1) {
            throw RateLimitException();
          }

          return 'Success';
        },
      );

      expect(result, 'Success');
      expect(calls, 2);
    });

    test('retries until maximum attempts are reached', () async {
      var calls = 0;

      expect(
        () => withBackoff(
          () async {
            calls++;
            throw RateLimitException();
          },
          retries: 2,
        ),
        throwsA(isA<RateLimitException>()),
      );

      await Future.delayed(const Duration(seconds: 4));

      expect(calls, 3);
    });

    test('does not retry other exceptions', () async {
      var calls = 0;

      expect(
        () => withBackoff(
          () async {
            calls++;
            throw Exception('Network error');
          },
        ),
        throwsException,
      );

      await Future.delayed(Duration.zero);

      expect(calls, 1);
    });
  });
}
