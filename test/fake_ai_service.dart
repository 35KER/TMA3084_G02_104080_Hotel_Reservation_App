import 'package:hotel_reservation_app/ai_service.dart';

/// A fake AiService for tests. No Firebase, no internet, no keys.
///
/// - [answer]: what ask() returns when nothing goes wrong.
/// - [error]: if set, ask() throws it instead (for example AiException('Boom')).
/// - [delay]: wait this long before answering (to test a loading state).
class FakeAiService implements AiService {
  FakeAiService({
    this.answer = '',
    this.error,
    this.delay = Duration.zero,
  });

  final String answer;
  final Object? error;
  final Duration delay;

  /// The prompts that were sent, so a test can check them.
  final List<String> prompts = [];

  @override
  Future<String> ask(String prompt) async {
    prompts.add(prompt);
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (error != null) throw error!;
    return answer;
  }
}