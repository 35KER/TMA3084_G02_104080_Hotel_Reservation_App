# LOGAI

| No | Prompt | What the AI gave | What I changed |
|----|--------|------------------|----------------|
| 1 | Write widget tests for AC1 to AC5 | Five named tests with exact messages and the date picker steps, but no test screen size | Nothing yet. Ran `flutter test` first to check the draft |
| 2 | Pasted the failing test log and asked why AC1 and AC4 failed | Reserve and the checkbox were off-screen in the 800x600 test window | Added the `openForm` helper (800x2400) |
| 3 | Asked why AC2, AC3 and AC5 passed without tapping Reserve | The form validates while typing, so the errors showed anyway | Noted them as false passes before the fix |
