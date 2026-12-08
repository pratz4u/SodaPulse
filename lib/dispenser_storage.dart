import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DispenserStorage {
  static final _preferences = SharedPreferencesAsync();
  static const _locationKey = 'dispenser.installationLocation';
  static const _activityKey = 'dispenser.activityLog';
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

  static void record(String event) {
    final timestamp = DateTime.now().toLocal().toString().substring(0, 19);
    _pendingWrite = _pendingWrite.then((_) async {
      try {
        final entries = await _preferences.getStringList(_activityKey) ?? [];
        final updated = [
          '$timestamp  ·  $event',
          ...entries.take(_maxLogEntries - 1),
        ];
        await _preferences.setStringList(_activityKey, updated);
      } catch (error) {
        debugPrint('Could not save dispenser activity: $error');
      }
    });
  }
}
