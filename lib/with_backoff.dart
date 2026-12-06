import 'package:hotel_reservation_app/ai_service.dart';

Future<T> withBackoff<T>(Future<T> Function() task, {int retries = 3}) async {
  var delay = const Duration(seconds: 1);
  for (var attempt = 0; ; attempt++) {
    try {
      return await task();
    } on RateLimitException {
      if (attempt >= retries) rethrow;
      await Future.delayed(delay);
      delay *= 2;
    }
  }
}
