import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare_client/app/app_theme.dart';
import 'package:mindcare_client/features/calendar/domain/awareness_dates.dart';
import 'package:mindcare_client/features/calendar/presentation/awareness_calendar_screen.dart';

void main() {
  test(
    'maternal date follows the first Wednesday rather than a fixed May date',
    () {
      final event = awarenessDates.singleWhere(
        (event) => event.id == 'maternal',
      );
      expect(event.start(2026), DateTime(2026, 5, 6));
      expect(event.start(2027), DateTime(2027, 5, 5));
      expect(event.start(2028), DateTime(2028, 5, 3));
    },
  );
  test(
    'month-long campaigns include the whole month and retain regional scope',
    () {
      final event = awarenessDates.singleWhere(
        (event) => event.id == 'mental-month',
      );
      expect(event.includes(DateTime(2027, 5, 31)), isTrue);
      expect(event.includes(DateTime(2027, 6, 1)), isFalse);
      expect(event.region, 'United States');
      expect(
        datesForYear(
          2027,
          focus: 'Men & boys',
        ).every((event) => event.focus == 'Men & boys'),
        isTrue,
      );
      expect(
        datesForYear(2027, focus: 'Women & girls').map((event) => event.id),
        containsAll(['women', 'maternal', 'menopause']),
      );
    },
  );
  testWidgets(
    'calendar changes months, selects a date and filters the annual agenda',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AwarenessCalendarScreen(initialDate: DateTime(2026, 10, 1)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('October 2026'), findsOneWidget);
      await tester.tap(find.text('10').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('World Mental Health Day'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('World Mental Health Day'), findsOneWidget);
      expect(find.text('World Menopause Day'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Year agenda'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Year agenda'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Women & girls').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('International Women’s Day'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('International Women’s Day'), findsOneWidget);
    },
  );
  testWidgets('calendar fits larger text on a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AwarenessCalendarScreen(initialDate: DateTime(2026, 5)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -800));
    await tester.pumpAndSettle();
  });
}
