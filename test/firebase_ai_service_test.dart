import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai_service.dart';
import 'package:hotel_reservation_app/firebase_ai_service.dart';

void main() {
  group('FirebaseAiService', () {
    test('returns the generated answer', () async {
      final service = FirebaseAiService(
        generateAnswer: (prompt) async => '  Hello from Gemini!  ',
      );

      final result = await service.ask('Hello');

      expect(result, 'Hello from Gemini!');
    });

    test('trims the question before sending it', () async {
      String? receivedPrompt;

      final service = FirebaseAiService(
        generateAnswer: (prompt) async {
          receivedPrompt = prompt;
          return 'Answer';
        },
      );

      await service.ask('  Hello  ');

      expect(receivedPrompt, 'Hello');
    });

    test('rejects an empty question', () async {
      final service = FirebaseAiService(
        generateAnswer: (prompt) async => 'Answer',
      );

      expect(
        () => service.ask('   '),
        throwsA(isA<AiException>()),
      );
    });

    test('rejects an empty AI response', () async {
      final service = FirebaseAiService(
        generateAnswer: (prompt) async => '   ',
      );

      expect(
        () => service.ask('Hello'),
        throwsA(isA<AiException>()),
      );
    });

    test('converts timeout into AiException', () async {
      final completer = Completer<String?>();

      final service = FirebaseAiService(
        timeout: const Duration(milliseconds: 10),
        generateAnswer: (prompt) => completer.future,
      );

      expect(
        () => service.ask('Hello'),
        throwsA(
          isA<AiException>().having(
            (e) => e.message,
            'message',
            contains('longer than 0 seconds'),
          ),
        ),
      );
    });

    test('converts network errors into AiException', () async {
      final service = FirebaseAiService(
        generateAnswer: (prompt) async {
          throw const SocketException('No connection');
        },
      );

      expect(
        () => service.ask('Hello'),
        throwsA(
          isA<AiException>().having(
            (e) => e.message,
            'message',
            contains('No internet connection'),
          ),
        ),
      );
    });

    test('converts unexpected errors into AiException', () async {
      final service = FirebaseAiService(
        generateAnswer: (prompt) async {
          throw Exception('Unexpected error');
        },
      );

      expect(
        () => service.ask('Hello'),
        throwsA(
          isA<AiException>().having(
            (e) => e.message,
            'message',
            contains('Something went wrong'),
          ),
        ),
      );
    });

    test('rethrows an existing AiException', () async {
      final service = FirebaseAiService(
        generateAnswer: (prompt) async {
          throw AiException('Test error');
        },
      );

      expect(
        () => service.ask('Hello'),
        throwsA(
          isA<AiException>().having(
            (e) => e.message,
            'message',
            'Test error',
          ),
        ),
      );
    });
  });
}
