import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.date,
    required this.mood,
    required this.note,
  });
  final String id;
  final DateTime date;
  final int mood;
  final String note;
  Map<String, Object> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'mood': mood,
    'note': note,
  };
  factory JournalEntry.fromJson(Map<String, dynamic> json) => JournalEntry(
    id: json['id'] as String,
    date: DateTime.parse(json['date'] as String),
    mood: json['mood'] as int,
    note: json['note'] as String,
  );
}

class WellbeingStore extends ChangeNotifier {
  WellbeingStore(this._preferences) {
    onboarded = _preferences.getBool('onboarded') ?? false;
    name = _preferences.getString('name') ?? '';
    goals = _preferences.getStringList('goals') ?? ['Feel calmer'];
    savedLessons = (_preferences.getStringList('savedLessons') ?? []).toSet();
    showInspiration = _preferences.getBool('showInspiration') ?? true;
    reduceMotion = _preferences.getBool('reduceMotion') ?? false;
    largerText = _preferences.getBool('largerText') ?? false;
    try {
      entries = (jsonDecode(_preferences.getString('entries') ?? '[]') as List)
          .map((e) => JournalEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      entries = [];
    }
  }
  final SharedPreferences _preferences;
  late bool onboarded;
  late String name;
  late List<String> goals;
  late Set<String> savedLessons;
  late List<JournalEntry> entries;
  late bool showInspiration;
  late bool reduceMotion;
  late bool largerText;

  Future<void> setPreference(String key, bool value) async {
    if (!['showInspiration', 'reduceMotion', 'largerText'].contains(key)) {
      throw ArgumentError.value(key, 'key');
    }
    if (await _save(() => _preferences.setBool(key, value))) {
      switch (key) {
        case 'showInspiration':
          showInspiration = value;
        case 'reduceMotion':
          reduceMotion = value;
        case 'largerText':
          largerText = value;
      }
      notifyListeners();
    }
  }

  String? storageError;
  String get displayName => name.trim().isEmpty ? 'friend' : name.trim();
  JournalEntry? get today {
    final now = DateTime.now();
    for (final entry in entries) {
      if (entry.date.year == now.year &&
          entry.date.month == now.month &&
          entry.date.day == now.day) {
        return entry;
      }
    }
    return null;
  }

  Future<bool> _save(Future<bool> Function() operation) async {
    try {
      if (!await operation()) {
        throw StateError('Local storage unavailable');
      }
      storageError = null;
      return true;
    } catch (_) {
      storageError =
          'Your changes could not be saved on this device. Please try again.';
      return false;
    } finally {
      notifyListeners();
    }
  }

  Future<bool> completeOnboarding(String newName, List<String> newGoals) async {
    final saved = await _save(() async {
      final nameSaved = await _preferences.setString('name', newName.trim());
      final goalsSaved = await _preferences.setStringList('goals', newGoals);
      if (!nameSaved || !goalsSaved) {
        return false;
      }
      return _preferences.setBool('onboarded', true);
    });
    if (saved) {
      name = newName.trim();
      goals = List.of(newGoals);
      onboarded = true;
      notifyListeners();
    }
    return saved;
  }

  Future<bool> saveEntry(int mood, String note) async {
    final now = DateTime.now();
    final entry = JournalEntry(
      id: now.microsecondsSinceEpoch.toString(),
      date: now,
      mood: mood,
      note: note.trim(),
    );
    final updated = [entry, ...entries];
    final saved = await _save(
      () => _preferences.setString(
        'entries',
        jsonEncode(updated.map((e) => e.toJson()).toList()),
      ),
    );
    if (saved) {
      entries = updated;
      notifyListeners();
    }
    return saved;
  }

  Future<void> deleteEntry(String id) async {
    final updated = entries.where((e) => e.id != id).toList();
    if (await _save(
      () => _preferences.setString(
        'entries',
        jsonEncode(updated.map((e) => e.toJson()).toList()),
      ),
    )) {
      entries = updated;
      notifyListeners();
    }
  }

  Future<void> toggleLesson(String id) async {
    final updated = {...savedLessons};
    if (!updated.remove(id)) {
      updated.add(id);
    }
    if (await _save(
      () => _preferences.setStringList('savedLessons', updated.toList()),
    )) {
      savedLessons = updated;
      notifyListeners();
    }
  }

  Future<void> clearPersonalData() async {
    final saved = await _save(() async {
      for (final key in [
        'name',
        'goals',
        'entries',
        'savedLessons',
        'onboarded',
        'showInspiration',
        'reduceMotion',
        'largerText',
      ]) {
        if (!await _preferences.remove(key)) {
          return false;
        }
      }
      return true;
    });
    if (saved) {
      name = '';
      goals = ['Feel calmer'];
      entries = [];
      savedLessons = {};
      onboarded = false;
      showInspiration = true;
      reduceMotion = false;
      largerText = false;
      notifyListeners();
    }
  }
}
