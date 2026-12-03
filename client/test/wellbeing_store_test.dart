import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare_client/core/state/wellbeing_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'reflections, intentions and bookmarks survive store recreation and can be deleted',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final store = WellbeingStore(preferences);
      expect(
        await store.completeOnboarding('  Ada  ', ['Sleep better']),
        isTrue,
      );
      expect(await store.saveEntry(2, ' A moment of quiet. '), isTrue);
      await store.toggleLesson('sleep');
      await store.setPreference('largerText', true);
      await store.setPreference('reduceMotion', true);
      final reloaded = WellbeingStore(preferences);
      expect(reloaded.name, 'Ada');
      expect(reloaded.largerText, isTrue);
      expect(reloaded.reduceMotion, isTrue);
      expect(reloaded.goals, ['Sleep better']);
      expect(reloaded.savedLessons, {'sleep'});
      expect(reloaded.today?.note, 'A moment of quiet.');
      await reloaded.deleteEntry(reloaded.entries.single.id);
      expect(WellbeingStore(preferences).entries, isEmpty);
      await reloaded.clearPersonalData();
      final cleared = WellbeingStore(preferences);
      expect(cleared.onboarded, isFalse);
      expect(cleared.largerText, isFalse);
      expect(cleared.reduceMotion, isFalse);
      expect(cleared.name, isEmpty);
      expect(cleared.savedLessons, isEmpty);
    },
  );
}
