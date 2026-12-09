import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DispenserStorage {
  static final _preferences = SharedPreferencesAsync();
  static const _locationKey = 'dispenser.installationLocation';
  static const _activityKey = 'dispenser.activityLog';
  static const _glassesServedKey = 'dispenser.glassesServed';
  static const _maxLogEntries = 250;
  static Future<void> _pendingWrite = Future.value();

  static Future<List<String>?> loadLocation() =>
      _preferences.getStringList(_locationKey);

  static Future<void> saveLocation(List<String> values) =>
      _preferences.setStringList(_locationKey, values);

  static Future<List<String>> loadActivity() async {
    await _pendingWrite;
    return await _preferences.getStringList(_activityKey) ?? [];
  }

  static int _countCompletedPours(List<String> entries) => entries.where((entry) {
        final separator = entry.indexOf('  ·  ');
        return separator >= 0 &&
            entry.substring(separator + '  ·  '.length).startsWith('Pour completed · ');
      }).length;

  static Future<int> loadGlassesServed() async {
    await _pendingWrite;
    final total = await _preferences.getInt(_glassesServedKey);
    return total ?? _countCompletedPours(
      await _preferences.getStringList(_activityKey) ?? [],
    );
  }

  static void record(String event) => _record(event);

  static void recordCompletedPour(String drink) =>
      _record('Pour completed · $drink', completedPour: true);

  static void _record(String event, {bool completedPour = false}) {
    final timestamp = DateTime.now().toLocal().toString().substring(0, 19);
    _pendingWrite = _pendingWrite.then((_) async {
      try {
        final entries = await _preferences.getStringList(_activityKey) ?? [];
        final savedTotal = await _preferences.getInt(_glassesServedKey);
        if (savedTotal == null || completedPour) {
          final total = savedTotal ?? _countCompletedPours(entries);
          await _preferences.setInt(_glassesServedKey, total + (completedPour ? 1 : 0));
        }
        final updated = [
          '$timestamp  ·  $event',
          ...entries.take(_maxLogEntries - 1),
        ];
        await _preferences.setStringList(_activityKey, updated);
      } catch (error) {
        debugPrint('Could not save dispenser data: $error');
      }
    });
  }
}
