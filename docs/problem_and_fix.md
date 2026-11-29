# Vibe Coding Task 6

## About this document

This records the problems found in the AI-generated widget tests for REQ-12 (booking form, AC1 to AC5) and how they were fixed.

- **AI tool:** ChatGPT
- **File affected:** `test/booking_form_test.dart`
- **Related files:** `docs/requirement.md`, `docs/ai_prompt.txt`, `docs/ai_draft.txt`, `docs/LOGAI.md`, `docs/LOGTEST.md`

## Problem found

-	AC1: The Reserve button is outside the visible test screen. The error says its position is Offset(387.0, 797.0), while the test screen is only 800 × 600.
-	AC4: The policy checkbox and Reserve button are also outside the visible screen. Their taps are not reaching the widgets, so the reservation does not complete.
-	AC2, AC3, AC5: Passed but their Reserve taps also missed. The errors only appeared because typing triggers validation.

## Solution

Increase the test screen height so every widget is visible, using a helper called `openForm`:

```dart
Future<void> openForm(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const MaterialApp(home: BookingFormPage()));
  await tester.pumpAndSettle();
}
```

Update the test setup for all tests.

Before:

```dart
await tester.pumpWidget(createTestWidget());
```

After:

```dart
await openForm(tester);
```

## Result

All 22 tests pass after the fix.
