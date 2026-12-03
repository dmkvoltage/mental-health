import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare_client/app/mindcare_app.dart';
import 'package:mindcare_client/core/state/wellbeing_store.dart';
import 'package:mindcare_client/features/chat/domain/chat_repository.dart';
import 'package:mindcare_client/features/home/presentation/home_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repository implements ChatRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<WellbeingStore> _store({bool onboarded = true}) async {
  SharedPreferences.setMockInitialValues({
    'onboarded': onboarded,
    'name': 'Kingo',
  });
  return WellbeingStore(await SharedPreferences.getInstance());
}

void main() {
  testWidgets('home screen opens the chat from its primary action', (
    tester,
  ) async {
    var openedChat = false;
    final store = await _store();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: store,
        child: MaterialApp(
          home: Scaffold(
            body: HomeScreen(
              onOpenChat: () => openedChat = true,
              onOpenTools: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('Let’s make room for you.'), findsOneWidget);
    await tester.ensureVisible(find.text('Start a conversation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start a conversation'));
    expect(openedChat, isTrue);
  });

  testWidgets('onboarding completes and saves a chosen name', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = await _store(onboarded: false);
    await tester.pumpWidget(
      MindCareApp(
        showStartup: false,
        chatRepository: _Repository(),
        wellbeingStore: store,
      ),
    );
    expect(find.text('A softer space\nfor your mind.'), findsOneWidget);
    await tester.ensureVisible(find.text('I’ll explore on my own'));
    await tester.tap(find.text('I’ll explore on my own'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ada');
    await tester.ensureVisible(find.text('Enter my space'));
    await tester.tap(find.text('Enter my space'));
    await tester.pumpAndSettle();
    expect(store.onboarded, isTrue);
    expect(store.name, 'Ada');
    final reloaded = WellbeingStore(await SharedPreferences.getInstance());
    expect(reloaded.onboarded, isTrue);
    expect(reloaded.name, 'Ada');
    expect(find.text('Let’s make room for you.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('check-in note is saved and appears in journal', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = await _store();
    await tester.pumpWidget(
      MindCareApp(
        showStartup: false,
        chatRepository: _Repository(),
        wellbeingStore: store,
      ),
    );
    await tester.tap(find.text('My journal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Write a reflection'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Good').last);
    await tester.enterText(
      find.byType(TextField).last,
      'A walk helped me feel more present.',
    );
    await tester.ensureVisible(find.text('Save my check-in'));
    await tester.tap(find.text('Save my check-in'));
    await tester.pumpAndSettle();
    expect(store.entries.single.note, 'A walk helped me feel more present.');
    final reloaded = WellbeingStore(await SharedPreferences.getInstance());
    expect(reloaded.entries.single.mood, 3);
    expect(reloaded.entries.single.note, store.entries.single.note);
    await tester.scrollUntilVisible(
      find.text('A walk helped me feel more present.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('A walk helped me feel more present.'), findsOneWidget);
  });

  testWidgets('phone navigation supports larger accessibility text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final store = await _store();
    await tester.pumpWidget(
      MindCareApp(
        showStartup: false,
        chatRepository: _Repository(),
        wellbeingStore: store,
      ),
    );
    for (final label in ['Explore', 'My journal', 'Care', 'Today']) {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('header opens search and settings and preferences persist', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = await _store();
    await tester.pumpWidget(
      MindCareApp(
        showStartup: false,
        chatRepository: _Repository(),
        wellbeingStore: store,
      ),
    );
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Comfort & appearance'), findsOneWidget);
    await tester.tap(find.text('Daily inspiration'));
    await tester.pumpAndSettle();
    expect(store.showInspiration, isFalse);
    expect(
      WellbeingStore(await SharedPreferences.getInstance()).showInspiration,
      isFalse,
    );
    await tester.tap(find.text('Larger text'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Reduce motion'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reduce motion'));
    await tester.pumpAndSettle();
    final restored = WellbeingStore(await SharedPreferences.getInstance());
    expect(restored.largerText, isTrue);
    expect(restored.reduceMotion, isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'sleep');
    await tester.pumpAndSettle();
    expect(find.text('A gentler way to end your day'), findsOneWidget);
    expect(find.text('When your mind feels too full'), findsNothing);
  });

  testWidgets('raised tools button opens a working breathing shortcut', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MindCareApp(
        showStartup: false,
        chatRepository: _Repository(),
        wellbeingStore: await _store(),
      ),
    );
    await tester.tap(find.byTooltip('Open quick tools'));
    await tester.pumpAndSettle();
    expect(find.text('What would help right now?'), findsOneWidget);
    await tester.tap(find.text('Take a breath'));
    await tester.pumpAndSettle();
    expect(find.text('Breathing space'), findsOneWidget);
    expect(find.text('Start exercise'), findsOneWidget);
  });

  for (final size in [
    const Size(360, 800),
    const Size(800, 1000),
    const Size(1440, 1000),
    const Size(1440, 700),
  ]) {
    testWidgets('all main destinations fit at ${size.width} x ${size.height}', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = await _store();
      await tester.pumpWidget(
        MindCareApp(
          showStartup: false,
          chatRepository: _Repository(),
          wellbeingStore: store,
        ),
      );
      await tester.pumpAndSettle();
      // Layout exceptions are reported by the test binding below.
      await tester.tap(find.byTooltip('Conversations'));
      await tester.pumpAndSettle();
      expect(find.text('Mira'), findsOneWidget);
      await tester.tap(find.byTooltip('Back to home'));
      await tester.pumpAndSettle();
      for (final label in ['Explore', 'My journal', 'Care', 'Today']) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        // Let the binding report full layout diagnostics.
      }
    });
  }
}
