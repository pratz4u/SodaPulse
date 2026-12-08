import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dispenser_storage.dart';

class SystemSettingsPage extends StatefulWidget {
  const SystemSettingsPage({super.key});

  @override
  State<SystemSettingsPage> createState() => _SystemSettingsPageState();
}

class _SystemSettingsPageState extends State<SystemSettingsPage> {
  static const _channel = MethodChannel('dispenser/system');
  late var _status = _readStatus();
  late var _activity = DispenserStorage.loadActivity();

  Future<Map<String, String>?> _readStatus() async {
    try {
      return await _channel.invokeMapMethod<String, String>('getStatus');
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, String>?>(
      future: _status,
      builder: (context, snapshot) {
        final status = snapshot.data;
        final fallback = snapshot.connectionState == ConnectionState.waiting
            ? 'Checking…'
            : snapshot.hasError
                ? 'Could not read device status'
                : 'Unavailable on this device';
        return Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: snapshot.connectionState == ConnectionState.waiting
                    ? null
                    : () => setState(() {
                          _status = _readStatus();
                          _activity = DispenserStorage.loadActivity();
                        }),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh'),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.network_check_rounded),
              title: const Text('Network'),
              subtitle: Text(status?['network'] ?? fallback),
            ),
            ListTile(
              leading: const Icon(Icons.power_rounded),
              title: const Text('Power'),
              subtitle: Text(status?['power'] ?? fallback),
            ),
            ListTile(
              leading: const Icon(Icons.wifi_rounded),
              title: const Text('Wi-Fi'),
              subtitle: Text(status?['wifi'] ?? fallback),
            ),
            const Divider(),
            ExpansionTile(
              leading: const Icon(Icons.history_rounded),
              title: const Text('Local activity log'),
              onExpansionChanged: (open) {
                if (open) {
                  setState(() => _activity = DispenserStorage.loadActivity());
                }
              },
              children: [
                FutureBuilder<List<String>>(
                  future: _activity,
                  builder: (context, activity) {
                    if (activity.hasError) {
                      return const ListTile(
                          title: Text('Could not read local activity.'));
                    }
                    if (!activity.hasData) {
                      return const ListTile(title: Text('Loading activity…'));
                    }
                    final entries = activity.data!;
                    if (entries.isEmpty) {
                      return const ListTile(
                          title: Text('No activity recorded yet.'));
                    }
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: SizedBox(
                        width: double.infinity,
                        child: SelectableText(entries.join('\n\n')),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class LocationSettingsPage extends StatefulWidget {
  const LocationSettingsPage({super.key});

  @override
  State<LocationSettingsPage> createState() => _LocationSettingsPageState();
}

class _LocationSettingsPageState extends State<LocationSettingsPage> {
  static const _labels = [
    'Site name',
    'Installation address',
    'City / region',
    'Pincode',
    'State',
    'Country',
  ];
  final _fields = List.generate(_labels.length, (_) => TextEditingController());
  late final _load = _loadLocation();
  bool _saving = false;
  String? _saveStatus;
  List<String> _savedLocation = const [];

  Future<void> _loadLocation() async {
    final values = await DispenserStorage.loadLocation();
    if (!mounted || values == null) return;
    _savedLocation = values;
    for (var index = 0;
        index < _fields.length && index < values.length;
        index++) {
      _fields[index].text = values[index];
    }
  }

  Future<void> _saveLocation() async {
    final values = _fields.map((field) => field.text.trim()).toList();
    setState(() {
      _saving = true;
      _saveStatus = null;
    });
    var status = 'Location saved.';
    var saved = false;
    try {
      await DispenserStorage.saveLocation(values);
      DispenserStorage.record('Installation location saved');
      saved = true;
    } catch (_) {
      status = 'Could not save the location.';
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saveStatus = status;
      if (saved) _savedLocation = values;
    });
  }

  @override
  void dispose() {
    for (final field in _fields) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _load,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Text('Could not load the location.');
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_savedLocation.any((value) => value.isNotEmpty))
              Card(
                margin: const EdgeInsets.only(bottom: 16),
                child: ListTile(
                  leading: const Icon(Icons.place_outlined),
                  title: Text(
                    _savedLocation.first.isEmpty
                        ? 'Saved location'
                        : _savedLocation.first,
                  ),
                  subtitle: Text(
                    _savedLocation
                        .skip(1)
                        .where((value) => value.isNotEmpty)
                        .join(', '),
                  ),
                ),
              ),
            for (var index = 0; index < _fields.length; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: _fields[index],
                  enabled: !_saving,
                  decoration: InputDecoration(
                    labelText: _labels[index],
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) {
                    if (_saveStatus != null) setState(() => _saveStatus = null);
                  },
                ),
              ),
            FilledButton.icon(
              onPressed: _saving ? null : _saveLocation,
              icon: const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving…' : 'Save location'),
            ),
            if (_saveStatus case final status?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Semantics(liveRegion: true, child: Text(status)),
              ),
          ],
        );
      },
    );
  }
}
