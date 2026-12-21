import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AutoClickerProApp());
}

class AutoClickerProApp extends StatelessWidget {
  const AutoClickerProApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TapPulse Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0D18),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E5FF),
          secondary: Color(0xFF7C4DFF),
          surface: Color(0xFF13182B),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF13182B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          elevation: 0,
        ),
      ),
      home: const MainNavigationShell(),
    );
  }
}

enum ClickMode { single, multi, swipe }
enum StopCondition { infinite, clicks, duration }

class TargetPoint {
  Offset position;
  int delayMs;
  String label;

  TargetPoint({
    required this.position,
    this.delayMs = 200,
    required this.label,
  });
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _tabIndex = 0;

  ClickMode _mode = ClickMode.single;
  StopCondition _stopCondition = StopCondition.infinite;

  int _intervalMs = 250;
  int _jitterMs = 25;
  int _maxClicks = 100;
  int _maxSeconds = 60;

  bool _hapticEnabled = true;
  bool _soundCue = false;

  bool _isRunning = false;
  int _totalClicks = 0;
  int _sessionClicks = 0;
  int _activeTargetIndex = 0;

  DateTime? _sessionStart;
  Timer? _clickTimer;
  Timer? _uiTimer;

  final List<String> _logs = [];
  final Random _rng = Random();

  final List<TargetPoint> _targets = [
    TargetPoint(
      position: const Offset(150, 120),
      delayMs: 250,
      label: 'T1',
    ),
    TargetPoint(
      position: const Offset(240, 210),
      delayMs: 350,
      label: 'T2',
    ),
  ];

  void _addLog(String message) {
    final now = DateTime.now();
    final ts =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}';

    setState(() {
      _logs.insert(0, '[$ts] $message');
      if (_logs.length > 80) {
        _logs.removeLast();
      }
    });
  }

  void _toggleEngine() {
    if (_isRunning) {
      _stopEngine('Stopped manually');
    } else {
      _startEngine();
    }
  }

  void _startEngine() {
    setState(() {
      _isRunning = true;
      _sessionClicks = 0;
      _sessionStart = DateTime.now();
      _activeTargetIndex = 0;
    });

    _addLog(
      'Engine started (${_mode.name.toUpperCase()} mode, '
      '${_intervalMs}ms base interval)',
    );

    _scheduleNextClick();

    _uiTimer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) {
        if (!mounted || !_isRunning) return;

        if (_stopCondition == StopCondition.duration &&
            _sessionStart != null) {
          final elapsed =
              DateTime.now().difference(_sessionStart!).inSeconds;

          if (elapsed >= _maxSeconds) {
            _stopEngine('Reached duration limit (${_maxSeconds}s)');
            return;
          }
        }

        setState(() {});
      },
    );
  }

  void _scheduleNextClick() {
    if (!_isRunning) return;

    final jitter = _jitterMs > 0
        ? _rng.nextInt(_jitterMs * 2 + 1) - _jitterMs
        : 0;

    int base = _intervalMs;

    if (_mode == ClickMode.multi && _targets.isNotEmpty) {
      base = _targets[_activeTargetIndex].delayMs;
    }

    final effectiveDelay = max(20, base + jitter);

    _clickTimer = Timer(
      Duration(milliseconds: effectiveDelay),
      () {
        if (!_isRunning || !mounted) return;

        _executeVirtualTap(effectiveDelay);

        if (_stopCondition == StopCondition.clicks &&
            _sessionClicks >= _maxClicks) {
          _stopEngine('Reached click limit ($_maxClicks clicks)');
          return;
        }

        _scheduleNextClick();
      },
    );
  }

  void _executeVirtualTap(int delayUsed) {
    if (_hapticEnabled) {
      HapticFeedback.lightImpact();
    }

    if (_soundCue) {
      SystemSound.play(SystemSoundType.click);
    }

    setState(() {
      _totalClicks++;
      _sessionClicks++;

      if (_mode == ClickMode.multi && _targets.isNotEmpty) {
        _activeTargetIndex =
            (_activeTargetIndex + 1) % _targets.length;
      }
    });

    if (_sessionClicks % 10 == 0 || _sessionClicks == 1) {
      _addLog(
        'Tap #$_sessionClicks fired (interval: ${delayUsed}ms)',
      );
    }
  }

  void _stopEngine(String reason) {
    _clickTimer?.cancel();
    _uiTimer?.cancel();

    setState(() {
      _isRunning = false;
    });

    _addLog('Engine stopped: $reason');
  }

  @override
  void dispose() {
    _clickTimer?.cancel();
    _uiTimer?.cancel();
    super.dispose();
  }

  double get _currentCps {
    if (_sessionStart == null || _sessionClicks == 0) {
      return 0;
    }

    final secs =
        DateTime.now().difference(_sessionStart!).inMilliseconds /
            1000.0;

    if (secs <= 0) return 0;

    return _sessionClicks / secs;
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildDashboard(),
      _buildTargetCanvas(),
      _buildLogsTab(),
      _buildSettingsTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0D18),
        elevation: 0,
        title: const Row(
          children: [
            Icon(
              Icons.gps_fixed_rounded,
              color: Color(0xFF00E5FF),
            ),
            SizedBox(width: 10),
            Text(
              'TapPulse Pro',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 14),
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: _isRunning
                  ? const Color(0x3300E676)
                  : const Color(0x22FFFFFF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isRunning
                    ? const Color(0xFF00E676)
                    : Colors.white24,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 8,
                  color: _isRunning
                      ? const Color(0xFF00E676)
                      : Colors.white54,
                ),
                const SizedBox(width: 6),
                Text(
                  _isRunning ? 'ACTIVE' : 'IDLE',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: pages[_tabIndex],
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF101526),
        indicatorColor: const Color(0x3300E5FF),
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          setState(() => _tabIndex = i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.tune_rounded),
            label: 'Control',
          ),
          NavigationDestination(
            icon: Icon(Icons.touch_app_rounded),
            label: 'Targets',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            label: 'Logs',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF14213D),
                Color(0xFF1F1638),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _isRunning
                  ? const Color(0xFF00E5FF)
                  : Colors.white12,
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statTile('Session', '$_sessionClicks', 'taps'),
                  _statTile(
                    'Speed',
                    _currentCps.toStringAsFixed(1),
                    'CPS',
                  ),
                  _statTile('Total', '$_totalClicks', 'all-time'),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _toggleEngine,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isRunning
                        ? const Color(0xFFFF5252)
                        : const Color(0xFF00E5FF),
                    foregroundColor: const Color(0xFF0A0D18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(
                    _isRunning
                        ? Icons.stop_rounded
                        : Icons.play_arrow_rounded,
                    size: 26,
                  ),
                  label: Text(
                    _isRunning
                        ? 'STOP AUTO CLICKER'
                        : 'START AUTO CLICKER',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Click Mode',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<ClickMode>(
                  segments: const [
                    ButtonSegment(
                      value: ClickMode.single,
                      label: Text('Single'),
                      icon: Icon(Icons.my_location),
                    ),
                    ButtonSegment(
                      value: ClickMode.multi,
                      label: Text('Multi'),
                      icon: Icon(Icons.control_point_duplicate),
                    ),
                    ButtonSegment(
                      value: ClickMode.swipe,
                      label: Text('Swipe'),
                      icon: Icon(Icons.swipe_rounded),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (v) {
                    setState(() => _mode = v.first);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Click Interval',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '$_intervalMs ms',
                      style: const TextStyle(
                        color: Color(0xFF00E5FF),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _intervalMs.toDouble(),
                  min: 20,
                  max: 2000,
                  divisions: 99,
                  onChanged: (v) {
                    setState(() => _intervalMs = v.round());
                  },
                ),
                const Divider(
                  height: 20,
                  color: Colors.white12,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Random Jitter',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '±$_jitterMs ms',
                      style: const TextStyle(
                        color: Color(0xFF7C4DFF),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _jitterMs.toDouble(),
                  min: 0,
                  max: 250,
                  divisions: 50,
                  activeColor: const Color(0xFF7C4DFF),
                  onChanged: (v) {
                    setState(() => _jitterMs = v.round());
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Stop Condition',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: StopCondition.values.map((c) {
                    return ChoiceChip(
                      label: Text(
                        c == StopCondition.infinite
                            ? 'Run Indefinitely'
                            : c == StopCondition.clicks
                                ? 'Max Clicks'
                                : 'Max Time',
                      ),
                      selected: _stopCondition == c,
                      onSelected: (_) {
                        setState(() => _stopCondition = c);
                      },
                    );
                  }).toList(),
                ),
                if (_stopCondition == StopCondition.clicks) ...[
                  const SizedBox(height: 10),
                  Text('Stop after $_maxClicks clicks'),
                  Slider(
                    value: _maxClicks.toDouble(),
                    min: 10,
                    max: 1000,
                    divisions: 99,
                    onChanged: (v) {
                      setState(() => _maxClicks = v.round());
                    },
                  ),
                ],
                if (_stopCondition == StopCondition.duration) ...[
                  const SizedBox(height: 10),
                  Text('Stop after $_maxSeconds seconds'),
                  Slider(
                    value: _maxSeconds.toDouble(),
                    min: 10,
                    max: 600,
                    divisions: 59,
                    onChanged: (v) {
                      setState(() => _maxSeconds = v.round());
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0x1A00E5FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0x4400E5FF),
            ),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.info_outline,
                color: Color(0xFF00E5FF),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'iOS does not allow ordinary third-party apps to tap '
                  'inside other apps. Use Targets to test patterns or '
                  'configure supported iOS accessibility features.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statTile(String label, String value, String unit) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        Text(
          '$label ($unit)',
          style: const TextStyle(
            fontSize: 11,
            color: Colors.white60,
          ),
        ),
      ],
    );
  }

  Widget _buildTargetCanvas() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Drag target markers to configure multi-point patterns.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white70,
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  setState(() {
                    final n = _targets.length + 1;
                    _targets.add(
                      TargetPoint(
                        position: Offset(
                          80.0 + (n * 25) % 180,
                          100.0 + (n * 30) % 200,
                        ),
                        delayMs: _intervalMs,
                        label: 'T$n',
                      ),
                    );
                  });
                },
                icon: const Icon(
                  Icons.add_circle,
                  color: Color(0xFF00E5FF),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            decoration: BoxDecoration(
              color: const Color(0xFF13182B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white12),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: _targets.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final target = entry.value;
                    final isActive =
                        _isRunning && _activeTargetIndex == idx;

                    final maxLeft =
                        max(0.0, constraints.maxWidth - 56);
                    final maxTop =
                        max(0.0, constraints.maxHeight - 56);

                    return Positioned(
                      left: target.position.dx.clamp(0.0, maxLeft),
                      top: target.position.dy.clamp(0.0, maxTop),
                      child: GestureDetector(
                        onPanUpdate: (d) {
                          setState(() {
                            target.position = Offset(
                              (target.position.dx + d.delta.dx)
                                  .clamp(0.0, maxLeft),
                              (target.position.dy + d.delta.dy)
                                  .clamp(0.0, maxTop),
                            );
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isActive
                                ? const Color(0xFF00E5FF)
                                : const Color(0x447C4DFF),
                            border: Border.all(
                              color: isActive
                                  ? Colors.white
                                  : const Color(0xFF00E5FF),
                              width: 2.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            target.label,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isActive
                                  ? Colors.black
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLogsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _logs.isEmpty ? 1 : _logs.length,
      itemBuilder: (context, index) {
        if (_logs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.only(top: 60),
              child: Text(
                'No events logged yet. Start the engine to record taps.',
                style: TextStyle(color: Colors.white54),
              ),
            ),
          );
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF13182B),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            _logs[index],
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: Color(0xFF80DEEA),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSettingsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: SwitchListTile(
            title: const Text('Haptic Feedback'),
            subtitle: const Text(
              'Vibration pulse on every simulated click',
            ),
            value: _hapticEnabled,
            onChanged: (v) {
              setState(() => _hapticEnabled = v);
            },
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: SwitchListTile(
            title: const Text('Click Sound Cue'),
            subtitle: const Text('Play a system click sound'),
            value: _soundCue,
            onChanged: (v) {
              setState(() => _soundCue = v);
            },
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.delete_outline,
              color: Colors.redAccent,
            ),
            title: const Text('Reset All Counters & Logs'),
            onTap: () {
              setState(() {
                _totalClicks = 0;
                _sessionClicks = 0;
                _logs.clear();
              });
            },
          ),
        ),
      ],
    );
  }
}
