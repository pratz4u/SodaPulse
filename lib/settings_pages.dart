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
  late var _glassesServed = DispenserStorage.loadGlassesServed();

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
                          _glassesServed = DispenserStorage.loadGlassesServed();
                        }),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh'),
              ),
            ),
            FutureBuilder<int>(
              future: _glassesServed,
              builder: (context, glasses) {
                final colors = Theme.of(context).colorScheme;
                return ListTile(
                  leading: Icon(Icons.local_drink_outlined, color: colors.primary),
                  title: const Text('Glasses served'),
                  subtitle: Text(glasses.hasError
                      ? 'Could not read the total'
                      : glasses.data?.toString() ?? 'Loading…'),
                  subtitleTextStyle: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                  tileColor: colors.primary.withValues(alpha: 0.09),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                );
              },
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

  Future<void> _loadLocation() async {
    final values = await DispenserStorage.loadLocation();
    if (!mounted || values == null) return;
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
    try {
      await DispenserStorage.saveLocation(values);
      DispenserStorage.record('Installation location saved');
    } catch (_) {
      status = 'Could not save the location.';
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saveStatus = status;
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
        final colors = Theme.of(context).colorScheme;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: Color.alphaBlend(colors.primary.withValues(alpha: 0.04), colors.surface),
            border: Border.all(color: colors.outlineVariant),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final paired = constraints.maxWidth >= 380;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildField(0),
                    const Divider(height: 1),
                    _buildField(1),
                    const Divider(height: 1),
                    if (paired) ...[
                      Row(
                        children: [
                          Expanded(child: _buildField(2)),
                          const SizedBox(width: 16),
                          Expanded(child: _buildField(3)),
                        ],
                      ),
                      const Divider(height: 1),
                      Row(
                        children: [
                          Expanded(child: _buildField(4)),
                          const SizedBox(width: 16),
                          Expanded(child: _buildField(5)),
                        ],
                      ),
                    ] else
                      for (var index = 2; index < _fields.length; index++) ...[
                        if (index > 2) const Divider(height: 1),
                        _buildField(index),
                      ],
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FilledButton.icon(
                            onPressed: _saving ? null : _saveLocation,
                            icon: const Icon(Icons.save_outlined),
                            label: Text(_saving ? 'Saving…' : 'Save location'),
                          ),
                          if (_saveStatus case final status?)
                            Semantics(liveRegion: true, child: Text(status)),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildField(int index) {
    final isAddress = index == 1;
    return TextField(
      controller: _fields[index],
      enabled: !_saving,
      minLines: 1,
      maxLines: isAddress ? 3 : 1,
      keyboardType: isAddress ? TextInputType.multiline : TextInputType.text,
      textInputAction: isAddress
          ? TextInputAction.newline
          : index == _fields.length - 1
              ? TextInputAction.done
              : TextInputAction.next,
      decoration: InputDecoration(
        labelText: _labels[index],
        floatingLabelBehavior: FloatingLabelBehavior.always,
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        isDense: true,
      ),
      onChanged: (_) {
        if (_saveStatus != null) setState(() => _saveStatus = null);
      },
    );
  }
}
