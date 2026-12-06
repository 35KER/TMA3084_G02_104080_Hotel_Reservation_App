abstract class AiService {
  Future<String> ask(String prompt);
}

class AiException implements Exception {
  AiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class RateLimitException extends AiException {
  RateLimitException() : super('Too many requests. Wait and try again.');
}
