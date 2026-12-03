import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare_client/features/startup/presentation/startup_screen.dart';
import 'package:mindcare_client/shared/branding/brain_mark.dart';

void main() {
  testWidgets('branded startup opens the app after its brief pulse', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: StartupGate(child: Scaffold(body: Text('Ready'))),
      ),
    );
    expect(find.byType(BrainMark), findsOneWidget);
    expect(find.text('Ready'), findsNothing);
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pump();
    expect(find.text('Ready'), findsOneWidget);
    expect(find.byType(StartupScreen), findsNothing);
  });
  testWidgets('startup respects reduced motion and still advances', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      const MaterialApp(
        home: StartupGate(child: Scaffold(body: Text('Ready'))),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsOneWidget);
  });
}
