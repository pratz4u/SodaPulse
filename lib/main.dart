import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dispenser_storage.dart';
import 'settings_pages.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const SmartSodaApp());
}

class SmartSodaApp extends StatelessWidget {
  const SmartSodaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Soda Dispenser',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0E17),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E5FF),
          secondary: Color(0xFFFF6B35),
          surface: Color(0xFF131A2A),
        ),
      ),
      home: const DispenserScreen(),
    );
  }
}

enum WaterMode {
  sparkling('Sparkling', Icons.bubble_chart_rounded, Color(0xFF00E5FF), '4°C • High CO₂'),
  lightSparkling('Light Sparkling', Icons.grain_rounded, Color(0xFF64FFDA), '5°C • Gentle CO₂'),
  cold('Cold', Icons.ac_unit_rounded, Color(0xFF448AFF), '4°C • Still Chilled'),
  hot('Hot', Icons.local_fire_department_rounded, Color(0xFFFF5252), '85°C • Purified Hot');

  final String label;
  final IconData icon;
  final Color color;
  final String subtitle;
  const WaterMode(this.label, this.icon, this.color, this.subtitle);
}

class FlavorOption {
  final String id;
  final String name;
  final String tagline;
  final Color primaryColor;
  final Color secondaryColor;
  final IconData icon;
  final int calories;

  const FlavorOption({
    required this.id,
    required this.name,
    required this.tagline,
    required this.primaryColor,
    required this.secondaryColor,
    required this.icon,
    required this.calories,
  });
}

class BoosterOption {
  final String id;
  final String name;
  final String benefit;
  final Color color;

  const BoosterOption({
    required this.id,
    required this.name,
    required this.benefit,
    required this.color,
  });
}

class DispenserScreen extends StatefulWidget {
  const DispenserScreen({super.key});

  @override
  State<DispenserScreen> createState() => _DispenserScreenState();
}

class _DispenserScreenState extends State<DispenserScreen> with TickerProviderStateMixin {
  WaterMode _selectedMode = WaterMode.sparkling;
  String? _selectedFlavorId;
  int _flavorStrength = 2; // 1 = Light, 2 = Regular, 3 = Extra, 4 = Max
  final Set<String> _selectedBoosters = {};
  static const _cupPrices = {100: 100, 200: 125, 300: 150, 400: 175, 500: 200};
  int _cupSizeMl = 300;
  bool _showSettingsButton = false;
  Timer? _settingsRevealTimer;
  bool _requireUpiPayment = true;
  bool _isUpiPaid = false;

  // Pour state
  bool _isPouring = false;
  bool _isReviewingOrder = false;
  double _pourProgress = 0.0;
  Timer? _pourTimer;
  final _pourAudio = AudioPlayer();
  Future<void> _pourAudioWork = Future.value();
  int _pourAudioRun = 0;
  Timer? _hotWaterNoticeTimer;
  bool _showHotWaterNotice = false;
  late final AnimationController _pourCelebration;
  String _pourMessage = '';
  FlavorOption? _pouredFlavor;
  late WaterMode _pouredMode;

  // Cartridge mock levels (0.0 to 1.0)
  final Map<String, double> _cartridgeLevels = {
    'blood_orange': 0.88,
    'cucumber': 0.76,
    'grapefruit': 0.92,
    'lemon': 0.65,
    'peach_mango': 0.81,
    'watermelon': 0.70,
    'guava': 0.84,
    'caffeine': 0.90,
    'electrolyte': 0.85,
  };

  double _co2Level = 0.82;

  late AnimationController _bubbleController;
  late final AnimationController _payHighlight;
  final _cartAudio = AudioPlayer();

  static const List<FlavorOption> _row1Flavors = [
    FlavorOption(
      id: 'lemon',
      name: 'Lemon',
      tagline: 'Classic Sharp Zest',
      primaryColor: Color(0xFFFFD600),
      secondaryColor: Color(0xFFFFFF8D),
      icon: Icons.bolt_rounded,
      calories: 0,
    ),
    FlavorOption(
      id: 'cucumber',
      name: 'Cucumber',
      tagline: 'Crisp Spa Refresh',
      primaryColor: Color(0xFF00E676),
      secondaryColor: Color(0xFF69F0AE),
      icon: Icons.eco_rounded,
      calories: 0,
    ),
    FlavorOption(
      id: 'watermelon',
      name: 'Watermelon',
      tagline: 'Chilled Summer Slice',
      primaryColor: Color(0xFFFF1744),
      secondaryColor: Color(0xFFFF8A80),
      icon: Icons.water_drop_rounded,
      calories: 5,
    ),
  ];

  static const List<FlavorOption> _row2Flavors = [
    FlavorOption(
      id: 'grapefruit',
      name: 'Grapefruit',
      tagline: 'Zesty Pink Tang',
      primaryColor: Color(0xFFFF4081),
      secondaryColor: Color(0xFFFF80AB),
      icon: Icons.spa_rounded,
      calories: 5,
    ),
    FlavorOption(
      id: 'guava',
      name: 'Guava',
      tagline: 'Pink Tropical Bliss',
      primaryColor: Color(0xFFD77AFF),
      secondaryColor: Color(0xFFEAB6FF),
      icon: Icons.favorite_rounded,
      calories: 10,
    ),
    FlavorOption(
      id: 'blood_orange',
      name: 'Blood Orange',
      tagline: 'Ruby Citrus Burst',
      primaryColor: Color(0xFFFF3D00),
      secondaryColor: Color(0xFFFF8A65),
      icon: Icons.wb_sunny_rounded,
      calories: 5,
    ),
    FlavorOption(
      id: 'peach_mango',
      name: 'Peach Mango',
      tagline: 'Tropical Velvet',
      primaryColor: Color(0xFFFF9100),
      secondaryColor: Color(0xFFFFD180),
      icon: Icons.local_florist_rounded,
      calories: 10,
    ),
  ];

  static const List<BoosterOption> _boosters = [
    BoosterOption(
      id: 'caffeine',
      name: 'Caffeine',
      benefit: '+60mg Natural Energy',
      color: Color(0xFFFFAB00),
    ),
    BoosterOption(
      id: 'electrolyte',
      name: 'Electrolyte',
      benefit: 'Na • K • Mg Hydration',
      color: Color(0xFF00B0FF),
    ),
  ];

  List<FlavorOption> get _allFlavors => [..._row1Flavors, ..._row2Flavors];

  FlavorOption? get _activeFlavor {
    if (_selectedFlavorId == null) return null;
    for (final f in _allFlavors) {
      if (f.id == _selectedFlavorId) return f;
    }
    return null;
  }

  Color get _activeAccentColor {
    if (_activeFlavor != null) return _activeFlavor!.primaryColor;
    return _selectedMode.color;
  }

  int get _totalPrice => _cupPrices[_cupSizeMl]!;

  @override
  void initState() {
    super.initState();
    DispenserStorage.record('Dispenser started');
    _bubbleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
    _pourCelebration = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4500),
    );
    _payHighlight = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void dispose() {
    _pourTimer?.cancel();
    _queuePourAudio(_pourAudio.dispose);
    _settingsRevealTimer?.cancel();
    _hotWaterNoticeTimer?.cancel();
    _pourCelebration.dispose();
    _payHighlight.dispose();
    unawaited(_cartAudio.dispose());
    _bubbleController.dispose();
    super.dispose();
  }

  void _selectWaterMode(WaterMode mode) {
    if (_isPouring) return;
    final changed = _selectedMode != mode;
    HapticFeedback.selectionClick();
    _hotWaterNoticeTimer?.cancel();
    setState(() {
      _selectedMode = mode;
      _showHotWaterNotice = mode == WaterMode.hot;
      if (mode == WaterMode.hot) {
        _selectedFlavorId = null;
        _selectedBoosters.clear();
      }
      if (mode == WaterMode.lightSparkling) _flavorStrength = 1;
      _isUpiPaid = false;
    });
    if (mode == WaterMode.hot) {
      _hotWaterNoticeTimer = Timer(const Duration(seconds: 3), () {
        setState(() => _showHotWaterNotice = false);
      });
    }
    if (changed) _acknowledgeCartAddition();
  }

  void _selectCupVolume(int ml) {
    if (_isPouring || _cupSizeMl == ml) return;
    HapticFeedback.selectionClick();
    setState(() {
      _cupSizeMl = ml;
      _isUpiPaid = false;
    });
  }

  void _toggleFlavor(String flavorId) {
    if (_isPouring) return;
    final adding = _selectedFlavorId != flavorId;
    HapticFeedback.lightImpact();
    setState(() {
      if (_selectedMode == WaterMode.hot) {
        _selectedMode = WaterMode.cold;
        _showHotWaterNotice = false;
      }
      _selectedFlavorId = adding ? flavorId : null;
      _isUpiPaid = false;
    });
    if (adding) _acknowledgeCartAddition();
  }

  void _toggleBooster(String boosterId) {
    if (_isPouring) return;
    final adding = !_selectedBoosters.contains(boosterId);
    HapticFeedback.lightImpact();
    setState(() {
      if (_selectedMode == WaterMode.hot) {
        _selectedMode = WaterMode.cold;
        _showHotWaterNotice = false;
      }
      if (adding) {
        _selectedBoosters.add(boosterId);
      } else {
        _selectedBoosters.remove(boosterId);
      }
      _isUpiPaid = false;
    });
    if (adding) _acknowledgeCartAddition();
  }

  void _acknowledgeCartAddition() {
    _payHighlight.forward(from: 0);
    unawaited(_playCartSound());
  }

  Future<void> _playCartSound() async {
    try {
      await _cartAudio.play(AssetSource('audio/cart_added.wav'), volume: 0.55);
    } catch (error) {
      debugPrint('Cart audio unavailable: $error');
    }
  }

  void _queuePourAudio(Future<void> Function() action) {
    _pourAudioWork = _pourAudioWork.then((_) async {
      try {
        await action();
      } catch (error) {
        debugPrint('Pour audio unavailable: $error');
      }
    });
  }

  Future<void> _reviewOrder() async {
    if (_isPouring || _isReviewingOrder) return;
    final accent = _activeAccentColor;
    final flavor = _activeFlavor;
    final selection = _buildDrinkSummary();
    final total = _totalPrice;
    final needsPayment = _requireUpiPayment && !_isUpiPaid;
    _isReviewingOrder = true;

    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: const Color(0xFF131A2A),
          insetPadding: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: accent.withValues(alpha: 0.6)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Review your drink',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        if (flavor == null)
                          Icon(_selectedMode.icon, size: 36, color: accent)
                        else
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              'assets/card_art/${flavor.id}.jpg',
                              width: 58,
                              height: 58,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                            ),
                          ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            selection,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total', style: TextStyle(fontSize: 16)),
                      Text(
                        '₹$total',
                        style: TextStyle(
                          color: accent,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(dialogContext, false),
                          child: const Text('Edit drink'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.black,
                          ),
                          onPressed: () => Navigator.pop(dialogContext, true),
                          child: Text(needsPayment ? 'Continue to pay' : 'Start pour'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      if (mounted && confirmed == true) _startPour();
    } finally {
      _isReviewingOrder = false;
    }
  }

  void _startPour() {
    if (_isPouring) return;
    if (_pourMessage.isNotEmpty) {
      _pourCelebration.stop();
      setState(() => _pourMessage = '');
    }
    if (_requireUpiPayment && !_isUpiPaid) {
      _showUpiDialog(autoPourAfterPay: true);
      return;
    }
    DispenserStorage.record('Pour started · ${_buildDrinkSummary()} · ₹$_totalPrice');
    HapticFeedback.heavyImpact();
    setState(() {
      _isPouring = true;
      _pourProgress = 0.0;
    });
    final pourSound = _activeFlavor != null
        ? 'soda_fizz.wav'
        : switch (_selectedMode) {
            WaterMode.sparkling => 'sparkling_pour.wav',
            WaterMode.lightSparkling => 'light_sparkling_pour.wav',
            WaterMode.cold => 'cold_pour.wav',
            WaterMode.hot => 'hot_pour.wav',
          };
    final audioRun = ++_pourAudioRun;
    _queuePourAudio(() async {
      if (!mounted || audioRun != _pourAudioRun) return;
      await _pourAudio.stop();
      await _pourAudio.setReleaseMode(ReleaseMode.stop);
      if (!mounted || audioRun != _pourAudioRun) return;
      await _pourAudio.play(AssetSource('audio/$pourSound'), volume: 0.65);
    });

    const tickMs = 50;
    final totalDurationMs = _cupSizeMl * 9;
    final elapsed = Stopwatch()..start();

    _pourTimer?.cancel();
    _pourTimer = Timer.periodic(const Duration(milliseconds: tickMs), (timer) {
      if (elapsed.elapsedMilliseconds >= totalDurationMs) {
        _finishPour();
      } else {
        setState(() => _pourProgress = elapsed.elapsedMilliseconds / totalDurationMs);
      }
    });
  }

  void _stopPourEarly() {
    if (!_isPouring) return;
    DispenserStorage.record('Pour stopped · ${_buildDrinkSummary()}');
    _pourTimer?.cancel();
    _pourAudioRun++;
    _queuePourAudio(_pourAudio.stop);
    setState(() {
      _isPouring = false;
      _pourProgress = 0.0;
    });
  }

  void _finishPour() {
    _pourTimer?.cancel();
    DispenserStorage.record('Pour completed · ${_buildDrinkSummary()}');
    HapticFeedback.mediumImpact();
    _pouredFlavor = _activeFlavor;
    _pouredMode = _selectedMode;
    final drinkTitle = _pouredFlavor == null
        ? 'Pure ${_pouredMode.label} Water'
        : '${_pouredFlavor!.name} ${_pouredMode.label}';
    _pourMessage = 'Dispensed $_cupSizeMl ml of $drinkTitle!';

    setState(() {
      _isPouring = false;
      _pourProgress = 0.0;
      _isUpiPaid = false;
      if (_selectedFlavorId != null) {
        _cartridgeLevels[_selectedFlavorId!] =
            ((_cartridgeLevels[_selectedFlavorId!] ?? 0.8) - 0.02 * _flavorStrength)
                .clamp(0.0, 1.0);
      }
      for (final b in _selectedBoosters) {
        _cartridgeLevels[b] = ((_cartridgeLevels[b] ?? 0.8) - 0.02).clamp(0.0, 1.0);
      }
      if (_selectedMode == WaterMode.sparkling || _selectedMode == WaterMode.lightSparkling) {
        _co2Level = (_co2Level - 0.01).clamp(0.0, 1.0);
      }
    });

    _pourCelebration.forward(from: 0);
  }

  void _showUpiDialog({bool autoPourAfterPay = false}) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: const Color(0xFF131A2A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: Colors.white.withOpacity(0.12)),
          ),
          child: Container(
            width: 440,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E676).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.qr_code_scanner_rounded,
                          color: Color(0xFF00E676), size: 28),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scan & Pay via UPI',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'GPay • PhonePe • Paytm • BHIM',
                            style: TextStyle(color: Colors.white60, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: Colors.white54),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: CustomPaint(
                    size: const Size(165, 165),
                    painter: _MockQrPainter(),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '₹$_totalPrice.00',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: _activeAccentColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _buildDrinkSummary(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: Colors.white.withOpacity(0.2)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          setState(() => _isUpiPaid = true);
                          DispenserStorage.record('Simulated UPI payment · ₹$_totalPrice');
                          Navigator.pop(ctx);
                          if (autoPourAfterPay) {
                            _startPour();
                          }
                        },
                        icon: const Icon(Icons.verified_rounded, color: Colors.black),
                        label: const Text(
                          'Simulate Payment Done',
                          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00E676),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _revealSettingsButton() {
    setState(() => _showSettingsButton = true);
    _settingsRevealTimer?.cancel();
    _settingsRevealTimer = Timer(const Duration(seconds: 10), () {
      setState(() => _showSettingsButton = false);
    });
  }

  void _showSettingsDialog() {
    _settingsRevealTimer?.cancel();
    setState(() => _showSettingsButton = false);
    var page = 0;
    const pageNames = [
      'Flavor and Volume Settings',
      'System Settings',
      'Location Settings',
      'Payment Settings',
    ];
    const pageIcons = [
      Icons.local_drink_outlined,
      Icons.monitor_heart_outlined,
      Icons.place_outlined,
      Icons.qr_code_rounded,
    ];

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => Dialog(
          backgroundColor: const Color(0xFF131A2A),
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: SizedBox(
            width: 700,
            height: 560,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.tune_rounded, color: Color(0xFF00E5FF)),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Dispenser Settings & Diagnostics',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close settings',
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const Divider(),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 174,
                          child: ListView(
                            primary: false,
                            children: [
                              for (var index = 0; index < pageNames.length; index++)
                                ListTile(
                                  dense: true,
                                  leading: Icon(pageIcons[index], size: 19),
                                  title: Text(pageNames[index]),
                                  selected: page == index,
                                  selectedColor: const Color(0xFF00E5FF),
                                  selectedTileColor: const Color(0x2222D3EE),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  onTap: () {
                                    FocusManager.instance.primaryFocus?.unfocus();
                                    updateDialog(() => page = index);
                                  },
                                ),
                            ],
                          ),
                        ),
                        const VerticalDivider(width: 24),
                        Expanded(
                          child: IndexedStack(
                            index: page,
                            children: [
                              SingleChildScrollView(
                                primary: false,
                                child: _buildFlavorAndVolumeSettings(
                                  () => updateDialog(() {}),
                                ),
                              ),
                              const SingleChildScrollView(
                                primary: false,
                                child: SystemSettingsPage(),
                              ),
                              ExcludeFocus(
                                excluding: page != 2,
                                child: const SingleChildScrollView(
                                  primary: false,
                                  child: LocationSettingsPage(),
                                ),
                              ),
                              SingleChildScrollView(
                                primary: false,
                                child: _buildPaymentSettings(() => updateDialog(() {})),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentSettings(VoidCallback refresh) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Require UPI Payment Before Pour'),
          subtitle: const Text('Turn off to allow free pours.'),
          value: _requireUpiPayment,
          onChanged: (enabled) {
            setState(() {
              _requireUpiPayment = enabled;
              _isUpiPaid = false;
            });
            DispenserStorage.record('UPI payment requirement ${enabled ? 'enabled' : 'disabled'}');
            refresh();
          },
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _isPouring ? null : () => _showUpiDialog(),
          icon: const Icon(Icons.qr_code_scanner_rounded),
          label: const Text('Scan & Pay via UPI'),
        ),
      ],
    );
  }

  Widget _buildFlavorAndVolumeSettings(VoidCallback refresh) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Default Cup Volume:',
                style: TextStyle(fontWeight: FontWeight.w600)),
            for (final ml in _cupPrices.keys)
              ChoiceChip(
                label: Text('$ml ml'),
                selected: _cupSizeMl == ml,
                selectedColor: const Color(0xFF00E5FF),
                labelStyle: TextStyle(
                  color: _cupSizeMl == ml ? Colors.black : Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                onSelected: _isPouring
                    ? null
                    : (_) {
                        _selectCupVolume(ml);
                        refresh();
                      },
              ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Multi-Chamber Cartridge & CO₂ Telemetry',
          style: TextStyle(fontWeight: FontWeight.w600, color: Colors.white70),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            _buildTelemetryPill('CO₂ Cylinder', _co2Level, const Color(0xFF00E5FF)),
            for (final f in _allFlavors)
              _buildTelemetryPill(
                  f.name, _cartridgeLevels[f.id] ?? 0.8, f.primaryColor),
            for (final b in _boosters)
              _buildTelemetryPill(
                  b.name, _cartridgeLevels[b.id] ?? 0.85, b.color),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _co2Level = 1.0;
                  for (final k in _cartridgeLevels.keys) {
                    _cartridgeLevels[k] = 1.0;
                  }
                });
                refresh();
              },
              icon: const Icon(Icons.refresh_rounded, color: Color(0xFF00E676)),
              label: const Text('Refill All Cartridges',
                  style: TextStyle(color: Color(0xFF00E676))),
            ),
        ],
      ),
      ],
    );
  }

  Widget _buildTelemetryPill(String name, double level, Color color) {
    final pct = (level * 100).round();
    return Container(
      width: 175,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              Text('$pct%', style: TextStyle(fontSize: 12, color: color)),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: level,
              minHeight: 5,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  String _buildDrinkSummary() {
    final parts = <String>[_selectedMode.label];
    if (_activeFlavor != null) {
      final strengthText = switch (_flavorStrength) {
        1 => 'Light',
        3 => 'Extra',
        4 => 'Max',
        _ => '',
      };
      parts.add('${strengthText.isNotEmpty ? '$strengthText ' : ''}${_activeFlavor!.name}');
    }
    for (final b in _boosters) {
      if (_selectedBoosters.contains(b.id)) {
        parts.add('+ ${b.name}');
      }
    }
    parts.add('($_cupSizeMl ml)');
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final accent = _activeAccentColor;
    final safePadding = MediaQuery.paddingOf(context);
    final isSparkling =
        _selectedMode == WaterMode.sparkling || _selectedMode == WaterMode.lightSparkling;

    return Scaffold(
      body: Stack(
        children: [
          // Dynamic ambient radial glow matching selected flavor/water mode
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.0, -0.15),
                radius: 1.15,
                colors: [
                  accent.withOpacity(0.18),
                  const Color(0xFF0A0E17),
                ],
              ),
            ),
          ),

          // Ambient animated bubbles when Sparkling or Light Sparkling is active
          if (isSparkling && !_isPouring)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _bubbleController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _BubbleFieldPainter(
                      progress: _bubbleController.value,
                      color: accent,
                      density: _selectedMode == WaterMode.sparkling ? 26 : 12,
                    ),
                  );
                },
              ),
            ),

          // Main UI matching Display1.png wireframe layout
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              child: Column(
                children: [
                  // TOP ROW: Settings | Sparkling | Light Sparkling | Cold | Hot | UPI
                  _buildTopBar(),

                  const SizedBox(height: 16),

                  // ROW 1 FLAVORS (3 Wide Cards)
                  Expanded(
                    flex: 11,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Row(
                        children: [
                          for (int i = 0; i < _row1Flavors.length; i++) ...[
                            if (i > 0) const SizedBox(width: 18),
                            Expanded(child: _buildFlavorCard(_row1Flavors[i], isLarge: true)),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ROW 2 FLAVORS (4 Cards)
                  Expanded(
                    flex: 10,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        children: [
                          for (int i = 0; i < _row2Flavors.length; i++) ...[
                            if (i > 0) const SizedBox(width: 16),
                            Expanded(
                              flex: _row2Flavors[i].id == 'peach_mango' ? 13 : 10,
                              child: _buildFlavorCard(_row2Flavors[i], isLarge: false),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // BOTTOM SECTION: Caffeine | [Pour Button + Status] | Electrolyte
                  Expanded(
                    flex: 9,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Left Booster: Caffeine
                        Expanded(
                          flex: 4,
                          child: _buildBoosterCard(_boosters[0]),
                        ),

                        const SizedBox(width: 18),

                        // Center Pour Hub + Drink Summary
                        Expanded(
                          flex: 5,
                          child: _buildCenterPourHub(accent),
                        ),

                        const SizedBox(width: 18),

                        // Right Booster: Electrolyte
                        Expanded(
                          flex: 4,
                          child: _buildBoosterCard(_boosters[1]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (!_showSettingsButton)
            Positioned(
              top: 0,
              left: 0,
              width: safePadding.left + 32,
              height: safePadding.top + 32,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onLongPress: _revealSettingsButton,
              ),
            ),

          if (_isPouring)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _bubbleController,
                  builder: (context, _) => CustomPaint(
                    painter: _BubbleFieldPainter(
                      progress: _bubbleController.value * 2,
                      color: accent,
                      density: 82,
                      foreground: true,
                    ),
                  ),
                ),
              ),
            ),

          // Full-screen subtle pouring overlay bar at bottom
          if (_isPouring)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LinearProgressIndicator(
                value: _pourProgress,
                minHeight: 6,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          if (_pourMessage.isNotEmpty)
            Positioned.fill(child: _buildPourCelebration()),
          if (_showHotWaterNotice)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF512820), Color(0xFF21151C)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFFF9A71)),
                      boxShadow: const [
                        BoxShadow(color: Color(0x66FF7043), blurRadius: 28),
                      ],
                    ),
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.local_fire_department_rounded,
                            color: Color(0xFFFFAB85), size: 32),
                        SizedBox(height: 8),
                        Text(
                          'HOT WATER WORKS BEST PURE',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'COLD FLAVORS AND BOOSTERS CLEARED',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPourCelebration() {
    final flavor = _pouredFlavor;
    final accent = flavor?.primaryColor ?? _pouredMode.color;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _pourCelebration,
        builder: (context, child) {
          final progress = _pourCelebration.value;
          if (progress == 1) return const SizedBox.shrink();
          final rise = Curves.easeInCubic.transform(progress);
          return Opacity(
            opacity: ((1 - progress) / 0.14).clamp(0.0, 1.0),
            child: CustomPaint(
              painter: _BubbleFieldPainter(
                progress: progress,
                color: accent,
                density: 56,
                foreground: true,
              ),
              child: Align(
                alignment: Alignment(0, 0.85 - 2.2 * rise),
                child: child,
              ),
            ),
          );
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          constraints: const BoxConstraints(maxWidth: 520),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              accent.withValues(alpha: 0.24),
              const Color(0xFF131A2A),
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent, width: 2),
            boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.30), blurRadius: 20)],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (flavor == null)
                Icon(_pouredMode.icon, color: accent, size: 40)
              else
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/card_art/${flavor.id}.jpg',
                    width: 54,
                    height: 54,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  '$_pourMessage\nEnjoy your drink!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return SizedBox(
      height: 58,
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: _showSettingsButton
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: _buildSettingsButton(),
                  )
                : null,
          ),

          const SizedBox(width: 14),

          // 4 Water Mode Buttons: Sparkling | Light Sparkling | Cold | Hot
          Expanded(
            child: Row(
              children: [
                for (int i = 0; i < WaterMode.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: WaterMode.values[i] == WaterMode.lightSparkling ? 12 : 10,
                    child: _buildWaterModeButton(WaterMode.values[i]),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(width: 14),

          // UPI Payment Button (Far Right)
          _buildUpiButton(),
        ],
      ),
    );
  }

  Widget _buildSettingsButton() {
    return Material(
      color: const Color(0xFF141C2E),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: _showSettingsDialog,
        borderRadius: BorderRadius.circular(8),
        child: const SizedBox.square(
          dimension: 30,
          child: Icon(
            Icons.settings_rounded,
            color: Colors.white70,
            size: 16,
            semanticLabel: 'Settings',
          ),
        ),
      ),
    );
  }

  Widget _buildWaterModeButton(WaterMode mode) {
    final isSelected = _selectedMode == mode;
    return GestureDetector(
      onTap: () => _selectWaterMode(mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? mode.color.withOpacity(0.22)
              : const Color(0xFF141C2E).withOpacity(0.9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? mode.color : Colors.white.withOpacity(0.10),
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: mode.color.withOpacity(0.28),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              mode.icon,
              color: isSelected ? mode.color : Colors.white60,
              size: 22,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                mode.label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? Colors.white : Colors.white70,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpiButton() {
    final activeColor = _isUpiPaid ? const Color(0xFF00E676) : const Color(0xFF00E5FF);
    return GestureDetector(
      onTap: () => _showUpiDialog(autoPourAfterPay: false),
      child: AnimatedBuilder(
        animation: _payHighlight,
        builder: (context, child) {
          final progress = _payHighlight.value;
          final pulse = sin(pi * progress).clamp(0.0, 1.0);
          return Transform.translate(
            offset: Offset(0, -5 * pulse),
            child: Transform.scale(
              scale: 1 + 0.05 * pulse,
              child: Container(
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: activeColor.withValues(alpha: 0.16 * pulse),
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.55 * pulse),
                      blurRadius: 20 * pulse,
                      spreadRadius: 2 * pulse,
                    ),
                  ],
                ),
                child: child,
              ),
            ),
          );
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 58,
          constraints: const BoxConstraints(minWidth: 112),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: _isUpiPaid
                ? const Color(0xFF00E676).withOpacity(0.2)
                : const Color(0xFF141C2E),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: activeColor.withOpacity(_isUpiPaid ? 0.9 : 0.45),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _isUpiPaid ? Icons.check_circle_rounded : Icons.qr_code_2_rounded,
                color: activeColor,
                size: 24,
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isUpiPaid ? 'PAID' : 'PAY',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: activeColor,
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    '₹$_totalPrice',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  DecorationImage _cardArtwork(String id, {required bool isSelected}) {
    return DecorationImage(
      image: AssetImage('assets/card_art/$id.jpg'),
      alignment: Alignment.centerRight,
      fit: BoxFit.fitHeight,
      opacity: isSelected ? 0.78 : 0.68,
      colorFilter: const ColorFilter.mode(Color(0x330A0E17), BlendMode.srcOver),
    );
  }

  Widget _buildFlavorCard(FlavorOption flavor, {required bool isLarge}) {
    final isSelected = _selectedFlavorId == flavor.id;
    return GestureDetector(
      onTap: () => _toggleFlavor(flavor.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isLarge ? 20 : 14,
          vertical: isLarge ? 14 : 10,
        ),
        decoration: BoxDecoration(
          image: _cardArtwork(flavor.id, isSelected: isSelected),
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    flavor.primaryColor.withOpacity(0.35),
                    flavor.secondaryColor.withOpacity(0.14),
                  ],
                )
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF151E30),
                    Color(0xFF101726),
                  ],
                ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected ? flavor.primaryColor : Colors.white.withOpacity(0.09),
            width: isSelected ? 2.4 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: flavor.primaryColor.withOpacity(0.32),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: isSelected
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.spaceBetween,
              children: [
                if (!isSelected)
                  Container(
                    padding: EdgeInsets.all(isLarge ? 10 : 8),
                    decoration: BoxDecoration(
                      color: flavor.primaryColor.withOpacity(0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      flavor.icon,
                      color: flavor.primaryColor,
                      size: isLarge ? 24 : 20,
                    ),
                  ),
                if (isSelected)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: _buildStrengthSelector(flavor.primaryColor),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                flavor.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isLarge ? 21 : 17,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 0.2,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                flavor.tagline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isLarge ? 13 : 11.5,
                  color: isSelected ? Colors.white.withOpacity(0.85) : Colors.white70,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStrengthSelector(Color accent) {
    final locked = _selectedMode == WaterMode.lightSparkling || _isPouring;
    const maxLevel = 4;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black38,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(maxLevel + 1, (index) {
          final isMaxButton = index == maxLevel;
          final level = isMaxButton ? maxLevel : index + 1;
          final active = _flavorStrength >= level;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: locked,
            onTap: () {
              if (locked) return;
              HapticFeedback.selectionClick();
              setState(() => _flavorStrength = level);
            },
            child: Container(
              constraints: const BoxConstraints(minWidth: 37, minHeight: 40),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              child: isMaxButton
                  ? Text(
                      'Max',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: active ? accent : (locked ? Colors.white24 : Colors.white70),
                      ),
                    )
                  : Icon(
                      Icons.water_drop_rounded,
                      size: 27,
                      color: active ? accent : Colors.white24,
                      semanticLabel: 'Intensity level $level',
                    ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildBoosterCard(BoosterOption booster) {
    final isSelected = _selectedBoosters.contains(booster.id);
    return GestureDetector(
      onTap: () => _toggleBooster(booster.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          image: _cardArtwork(booster.id, isSelected: isSelected),
          color: isSelected
              ? booster.color.withOpacity(0.22)
              : const Color(0xFF141C2E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? booster.color : Colors.white.withOpacity(0.10),
            width: isSelected ? 2.2 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: booster.color.withOpacity(0.25),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  booster.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.add_circle_outline_rounded,
                  color: isSelected ? booster.color : Colors.white70,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              booster.benefit,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterPourHub(Color accent) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Live selection readout & cup size selector
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white10),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _buildDrinkSummary(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<int>(
                enabled: !_isPouring,
                tooltip: 'Choose drink volume',
                initialValue: _cupSizeMl,
                onSelected: _selectCupVolume,
                itemBuilder: (context) => [
                  for (final ml in _cupPrices.keys)
                    PopupMenuItem(value: ml, child: Text('$ml ml · ₹${_cupPrices[ml]}')),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$_cupSizeMl ml',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: accent,
                        ),
                      ),
                      Icon(Icons.arrow_drop_down, size: 16, color: accent),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // Prominent Center POUR Button (Matches bottom-center "Pour" box in wireframe)
        Expanded(
          child: GestureDetector(
            onTap: _isPouring ? _stopPourEarly : _reviewOrder,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _isPouring
                      ? [const Color(0xFFFF5252), const Color(0xFFFF1744)]
                      : [accent, Color.lerp(accent, Colors.white, 0.25)!],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: (_isPouring ? const Color(0xFFFF1744) : accent).withOpacity(0.45),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (_isPouring)
                    Positioned.fill(
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: _pourProgress,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.22),
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _isPouring ? Icons.stop_circle_rounded : Icons.local_drink_rounded,
                        color: Colors.black,
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _isPouring
                            ? 'POURING ${(_pourProgress * 100).round()}%  (TAP TO STOP)'
                            : 'POUR',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BubbleFieldPainter extends CustomPainter {
  final double progress;
  final Color color;
  final int density;
  final bool foreground;

  _BubbleFieldPainter({
    required this.progress,
    required this.color,
    required this.density,
    this.foreground = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final rng = Random(42);
    final outline = Color.lerp(color, Colors.white, 0.45)!;

    for (int i = 0; i < density; i++) {
      final baseX = rng.nextDouble() * size.width;
      final speed = 0.6 + rng.nextDouble() * 1.1;
      final radius = foreground
          ? 5.0 + rng.nextDouble() * 11.0
          : 2.0 + rng.nextDouble() * 5.5;
      final phase = rng.nextDouble();

      final yNorm = (phase + progress * speed) % 1.0;
      final y = size.height * (1.0 - yNorm);
      final wobble = sin((yNorm * 6 * pi) + i) * 10;

      final center = Offset(baseX + wobble, y);
      final visibility = 1.0 - yNorm;
      paint.style = PaintingStyle.fill;
      paint.color = color.withValues(alpha: 0.06 + visibility * 0.14);
      canvas.drawCircle(center, radius, paint);
      if (foreground) {
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = outline.withValues(alpha: 0.2 + visibility * 0.3);
        canvas.drawCircle(center, radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BubbleFieldPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.density != density ||
      oldDelegate.foreground != foreground;
}

class _MockQrPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    const grid = 21;
    final cell = size.width / grid;
    final rng = Random(2026);

    void drawFinder(int gx, int gy) {
      canvas.drawRect(Rect.fromLTWH(gx * cell, gy * cell, 7 * cell, 7 * cell), paint);
      canvas.drawRect(
        Rect.fromLTWH((gx + 1) * cell, (gy + 1) * cell, 5 * cell, 5 * cell),
        Paint()..color = Colors.white,
      );
      canvas.drawRect(
        Rect.fromLTWH((gx + 2) * cell, (gy + 2) * cell, 3 * cell, 3 * cell),
        paint,
      );
    }

    drawFinder(0, 0);
    drawFinder(grid - 7, 0);
    drawFinder(0, grid - 7);

    for (int y = 0; y < grid; y++) {
      for (int x = 0; x < grid; x++) {
        final inTopLeft = x < 8 && y < 8;
        final inTopRight = x >= grid - 8 && y < 8;
        final inBottomLeft = x < 8 && y >= grid - 8;
        if (inTopLeft || inTopRight || inBottomLeft) continue;

        if (rng.nextBool()) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell + 0.5, y * cell + 0.5, cell - 1, cell - 1),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
