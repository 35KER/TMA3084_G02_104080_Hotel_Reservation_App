import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai_screen.dart';
import 'package:hotel_reservation_app/ai_service.dart';

import 'fake_ai_service.dart';

// These tests use a fake service, so there is no Firebase, no internet,
// no key and no live credentials.

// Fails on the first call and works on the second (for the Try Again test).
class _FailOnceService implements AiService {
  int calls = 0;

  @override
  Future<String> ask(String prompt) async {
    calls++;
    if (calls == 1) throw AiException('First try failed');
    return 'Second try worked';
  }
}

Future<void> pumpAiScreen(WidgetTester tester, AiService service) async {
  // Tall screen so the whole page fits.
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(MaterialApp(home: AiScreen(service: service)));
}

Future<void> askQuestion(WidgetTester tester, String question) async {
  await tester.enterText(find.byType(TextField), question);
  await tester.tap(find.text('Ask'));
  await tester.pumpAndSettle();
}

void main() {
  group('AiScreen', () {
    testWidgets('empty: shows the hint before any question', (tester) async {
      await pumpAiScreen(tester, FakeAiService());

      expect(find.text('Ask AI'), findsOneWidget);
      expect(find.text('Your Question'), findsOneWidget);
      expect(find.text('Gemini Response'), findsOneWidget);
      expect(find.text('Your answer will appear here.'), findsOneWidget);
    });

    testWidgets('success: shows the answer and sends the question',
        (tester) async {
      final fake = FakeAiService(answer: 'A double room fits 2 guests.');
      await pumpAiScreen(tester, fake);

      await askQuestion(tester, 'Can 3 people stay in a double room?');

      expect(
        find.textContaining('A double room fits 2 guests.', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Your answer will appear here.'), findsNothing);
      expect(fake.prompts, ['Can 3 people stay in a double room?']);
    });

    testWidgets('error: shows the message and a Try Again button',
        (tester) async {
      await pumpAiScreen(
        tester,
        FakeAiService(error: AiException('Network is down')),
      );

      await askQuestion(tester, 'Hello');

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Network is down'), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
    });

    testWidgets('timeout: shows the timeout message', (tester) async {
      await pumpAiScreen(
        tester,
        FakeAiService(
          error: AiException('The AI took longer than 20 seconds. Try again.'),
        ),
      );

      await askQuestion(tester, 'Hello');

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.textContaining('longer than 20 seconds'), findsOneWidget);
    });

    testWidgets('Try Again asks the same question again', (tester) async {
      final service = _FailOnceService();
      await pumpAiScreen(tester, service);

      await askQuestion(tester, 'Hello');
      expect(find.text('First try failed'), findsOneWidget);

      await tester.tap(find.text('Try Again'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Second try worked', findRichText: true),
        findsOneWidget,
      );
      expect(service.calls, 2);
    });

    testWidgets('a blank question does nothing', (tester) async {
      final fake = FakeAiService(answer: 'Should not be used');
      await pumpAiScreen(tester, fake);

      await askQuestion(tester, '   ');

      expect(fake.prompts, isEmpty);
      expect(find.text('Your answer will appear here.'), findsOneWidget);
    });

    testWidgets('loading: shows a thinking message while waiting',
        (tester) async {
      await pumpAiScreen(
        tester,
        FakeAiService(answer: 'Done', delay: const Duration(seconds: 1)),
      );

      await tester.enterText(find.byType(TextField), 'Hi');
      await tester.tap(find.text('Ask'));
      await tester.pump();

      expect(find.text('Gemini is thinking...'), findsOneWidget);

      // Let the fake answer arrive.
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.textContaining('Done', findRichText: true), findsOneWidget);
    });

    testWidgets('typing a new question clears the old answer', (tester) async {
      await pumpAiScreen(tester, FakeAiService(answer: 'Old answer'));

      await askQuestion(tester, 'First question');
      expect(
        find.textContaining('Old answer', findRichText: true),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), 'Second question');
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Old answer', findRichText: true),
        findsNothing,
      );
      expect(find.text('Your answer will appear here.'), findsOneWidget);
    });
  });
}