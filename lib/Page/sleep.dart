// lib/Page/sleep.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:alarm/alarm.dart';
import 'package:alarm/utils/alarm_set.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:sleepy_pandas/Page/homepage.dart';

class SleepPage extends StatefulWidget {
  const SleepPage({super.key});

  @override
  State<SleepPage> createState() => _SleepPageState();
}

class _SleepPageState extends State<SleepPage> {
  
  int _currentView = 0;

  // Picker = JAM BANGUN (00:00 - 23:59)
  int selectedHour = 7;
  int selectedMinute = 30;

  DateTime? _wakeTime;

  // ===== Hive =====
  late final Box _userBox;
  late final Box _sleepBox;
  String _name = "User";

  DateTime? _sleepStart;
  DateTime? _sleepEnd;

  // ===== Alarm =====
  static const int _alarmId = 777;
  StreamSubscription<AlarmSet>? _alarmSub;

  bool _dialogShowing = false;

  @override
  void initState() {
    super.initState();

    _userBox = Hive.box('userBox');
    _sleepBox = Hive.box('sleepBox');

    _loadName();

    // Dengerin alarm bunyi
    _alarmSub = Alarm.ringing.listen((AlarmSet ringSet) async {
      if (!mounted) return;

      for (final alarm in ringSet.alarms) {
        if (alarm.id != _alarmId) continue;

        setState(() {
          _wakeTime = alarm.dateTime;
          _currentView = 1;
        });

        // Jangan stop alarm disini ya. Biar audio tetep bunyi sampai user OK.
        await _handleWakeUp(triggeredByAlarm: true);
        break;
      }
    });
  }

  @override
  void dispose() {
    _alarmSub?.cancel();
    super.dispose();
  }

  void _loadName() {
    final n = _userBox.get('name') as String?;
    final clean = (n ?? '').trim();
    setState(() => _name = clean.isEmpty ? "User" : clean);
  }

  // ---------- Utils ----------
  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatDuration(Duration d) {
    final totalMinutes = d.inMinutes;
    final hh = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final mm = (totalMinutes % 60).toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  DateTime _buildNextWakeTime(int hour, int minute) {
    final now = DateTime.now();
    final candidate = DateTime(now.year, now.month, now.day, hour, minute);
    return candidate.isBefore(now)
        ? candidate.add(const Duration(days: 1))
        : candidate;
  }

  Future<void> _saveSleepLog({
    required DateTime start,
    required DateTime end,
    required DateTime wakeTime,
  }) async {
    final duration = end.difference(start);

    final log = <String, dynamic>{
      'start': start.toIso8601String(),
      'end': end.toIso8601String(),
      'wakeTime': wakeTime.toIso8601String(),
      'durationMinutes': duration.inMinutes,
    };

    final List existing =
        (_sleepBox.get('logs') as List?)?.toList(growable: true) ?? [];

    existing.add(log);
    await _sleepBox.put('logs', existing);
  }

  Future<void> _scheduleAlarm(DateTime wake) async {
    final alarmSettings = AlarmSettings(
      id: _alarmId,
      dateTime: wake,

      assetAudioPath: 'assets/sound/alarms.mp3',

      loopAudio: true,
      vibrate: true,
      warningNotificationOnKill: true,
      androidFullScreenIntent: true,

      volumeSettings: VolumeSettings.fade(
        volume: 1.0,
        fadeDuration: const Duration(seconds: 1),
        volumeEnforced: true,
      ),

      notificationSettings: NotificationSettings(
        title: 'Sleepy Pandas',
        body: 'Waktunya bangun (${_formatTime(wake)})',
        stopButton: 'Stop',
      ),
    );

    // stop alarm lama -> set baru
    await Alarm.stop(_alarmId);
    await Alarm.set(alarmSettings: alarmSettings);
  }

  // ---------- Flow ----------
  Future<void> _startSleepNow() async {
    final now = DateTime.now();
    final wake = _buildNextWakeTime(selectedHour, selectedMinute);

    _sleepStart = now;
    _sleepEnd = null;

    await _scheduleAlarm(wake);

    setState(() {
      _wakeTime = wake;
      _currentView = 1;
    });
  }

  Future<void> _resetToSetScreen() async {
    
    setState(() {
      _currentView = 0;
      _wakeTime = null;
      _sleepStart = null;
      _sleepEnd = null;
      _dialogShowing = false;
    });
  }

  void _goHome() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomePage(),
        transitionDuration: const Duration(milliseconds: 180),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  Future<void> _handleWakeUp({required bool triggeredByAlarm}) async {
    if (!mounted) return;
    if (_dialogShowing) return;

    _dialogShowing = true;

    final wake = _wakeTime ?? DateTime.now();
    final start = _sleepStart ?? DateTime.now();

    _sleepEnd = DateTime.now();
    final end = _sleepEnd!;
    final duration = end.difference(start);

    // Simpen log dulu (nggak stop alarm di sini!)
    await _saveSleepLog(start: start, end: end, wakeTime: wake);
    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Bangun!'),
        content: Text(
          'Waktu bangun: ${_formatTime(wake)}\n'
          'Durasi tidur: ${_formatDuration(duration)}',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              // Stop alarm di SINI biar suara berhenti pas user OK
              await Alarm.stop(_alarmId);

              if (mounted) Navigator.of(context).pop();
              await _resetToSetScreen();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );

    _dialogShowing = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF20223F),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: _currentView == 0
              ? SetSleepScreen(
                  key: const ValueKey("set"),
                  selectedHour: selectedHour,
                  selectedMinute: selectedMinute,
                  onHourChanged: (v) => setState(() => selectedHour = v),
                  onMinuteChanged: (v) => setState(() => selectedMinute = v),
                  onStart: _startSleepNow,
                  onLater: _goHome,
                )
              : SleepScreen(
                  key: const ValueKey("sleep"),
                  name: _name,
                  wakeTime: _wakeTime ?? DateTime.now(),
                  onExit: () async {
                    await _handleWakeUp(triggeredByAlarm: false);
                  },
                ),
        ),
      ),
    );
  }
}

class SetSleepScreen extends StatelessWidget {
  final int selectedHour;
  final int selectedMinute;
  final ValueChanged<int> onHourChanged;
  final ValueChanged<int> onMinuteChanged;
  final VoidCallback onStart;
  final VoidCallback onLater;

  const SetSleepScreen({
    super.key,
    required this.selectedHour,
    required this.selectedMinute,
    required this.onHourChanged,
    required this.onMinuteChanged,
    required this.onStart,
    required this.onLater,
  });

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF00B3A6);

    final hours = List.generate(24, (i) => i);
    final minutes = List.generate(60, (i) => i);

    return Scaffold(
      backgroundColor: const Color(0xFF20223F),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 100),
            Center(
              child: Text(
                'Pilih waktu bangun tidur mu',
                style: GoogleFonts.urbanist(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 100),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _pickerBox(
                  value: selectedHour,
                  items: hours,
                  onChanged: onHourChanged,
                ),
                const SizedBox(width: 14),
                Text(
                  ':',
                  style: GoogleFonts.urbanist(
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 14),
                _pickerBox(
                  value: selectedMinute,
                  items: minutes,
                  onChanged: onMinuteChanged,
                ),
              ],
            ),
            const SizedBox(height: 42),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: GoogleFonts.urbanist(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                children: const [
                  TextSpan(
                    text: 'Waktu tidur ideal yang cukup adalah\nselama ',
                  ),
                  TextSpan(
                    text: '8 jam',
                    style: TextStyle(
                      color: Color(0xFFFF5C5C),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: teal,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(40),
                        ),
                        elevation: 0,
                      ),
                      onPressed: onStart,
                      child: Text(
                        'Tidur sekarang',
                        style: GoogleFonts.urbanist(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: onLater,
                    child: Text(
                      'Nanti saja',
                      style: GoogleFonts.urbanist(
                        color: Colors.white70,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pickerBox({
    required int value,
    required List<int> items,
    required ValueChanged<int> onChanged,
  }) {
    const highlightColor = Color(0xFF475268);

    final itemCount = items.length;
    const int repeat = 5000;
    final int initialIndex = repeat * itemCount + value;

    return SizedBox(
      width: 96,
      height: 190,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 84,
            height: 78,
            decoration: BoxDecoration(
              color: highlightColor.withOpacity(0.85),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          CupertinoPicker.builder(
            scrollController: FixedExtentScrollController(
              initialItem: initialIndex,
            ),
            backgroundColor: Colors.transparent,
            itemExtent: 64,
            magnification: 1.12,
            useMagnifier: true,
            selectionOverlay: const SizedBox.shrink(),
            childCount: itemCount * repeat * 2,
            onSelectedItemChanged: (index) {
              final real = index % itemCount;
              onChanged(items[real]);
            },
            itemBuilder: (context, index) {
              final real = index % itemCount;
              final num = items[real];
              final bool isSelected = (num == value);

              return Center(
                child: Text(
                  num.toString().padLeft(2, '0'),
                  style: GoogleFonts.urbanist(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    color: isSelected ? Colors.white : Colors.white54,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// =======================
// SLEEP SCREEN
// =======================
class SleepScreen extends StatefulWidget {
  final String name;
  final DateTime wakeTime;
  final VoidCallback onExit;

  const SleepScreen({
    super.key,
    required this.name,
    required this.wakeTime,
    required this.onExit,
  });

  @override
  State<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends State<SleepScreen>
    with SingleTickerProviderStateMixin {
  late DateTime now;
  late Timer _timer;
  late AnimationController _waveCtrl;
  double dragOffset = 0;

  @override
  void initState() {
    super.initState();

    now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => now = DateTime.now());
    });

    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _timer.cancel();
    _waveCtrl.dispose();
    super.dispose();
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _onDragEnd() {
    if (dragOffset < -120) {
      widget.onExit();
    } else {
      setState(() => dragOffset = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = const Color(0xFF161828);
    final waveColor = Colors.white.withOpacity(0.15);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: GestureDetector(
          onVerticalDragUpdate: (details) {
            setState(() {
              dragOffset += details.delta.dy;
              if (dragOffset > 0) dragOffset = dragOffset.clamp(0, 200);
              if (dragOffset < -200) dragOffset = -200;
            });
          },
          onVerticalDragEnd: (_) => _onDragEnd(),
          child: Stack(
            children: [
              Container(
                width: double.infinity,
                color: bg,
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: 'Selamat tidur, ',
                              style: GoogleFonts.urbanist(
                                color: Colors.white.withOpacity(0.95),
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            TextSpan(
                              text: widget.name,
                              style: GoogleFonts.urbanist(
                                color: Colors.white.withOpacity(0.85),
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _formatTime(now),
                            style: GoogleFonts.urbanist(
                              fontSize: 44,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Waktu bangun: ${_formatTime(widget.wakeTime)}',
                            style: GoogleFonts.urbanist(
                              color: Colors.white.withOpacity(0.65),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 140,
                      child: AnimatedBuilder(
                        animation: _waveCtrl,
                        builder: (context, child) {
                          return CustomPaint(
                            painter: WavePainter(
                              animationValue: _waveCtrl.value,
                              waveColor: waveColor,
                            ),
                            child: Container(),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    Column(
                      children: [
                        Icon(
                          Icons.keyboard_arrow_up,
                          size: 22,
                          color: Colors.white.withOpacity(0.7),
                        ),
                        Icon(
                          Icons.keyboard_arrow_up,
                          size: 12,
                          color: Colors.white.withOpacity(0.6),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Geser ke atas untuk bangun',
                          style: GoogleFonts.urbanist(
                            color: Colors.white.withOpacity(0.6),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 28),
                      ],
                    ),
                  ],
                ),
              ),
              if (dragOffset < 0)
                Positioned.fill(
                  child: Opacity(
                    opacity: (dragOffset.abs() / 200).clamp(0.0, 0.7),
                    child: Container(color: Colors.black),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// =======================
// WAVE PAINTER
// =======================
class WavePainter extends CustomPainter {
  final double animationValue;
  final Color waveColor;

  WavePainter({required this.animationValue, required this.waveColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = waveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final path1 = Path();
    final path2 = Path();

    final double amplitude = size.height * 0.18;
    final double centerY = size.height * 0.5;

    for (double x = 0; x <= size.width; x++) {
      final double dx = x / size.width * 2 * math.pi * 1.5;
      final double y =
          centerY + math.sin(dx + animationValue * 2 * math.pi) * amplitude;
      if (x == 0) {
        path1.moveTo(x, y);
      } else {
        path1.lineTo(x, y);
      }
    }

    for (double x = 0; x <= size.width; x++) {
      final double dx = x / size.width * 2 * math.pi * 1.1;
      final double y =
          centerY +
          math.sin(dx - animationValue * 2 * math.pi + 1.2) * (amplitude * 0.9);
      if (x == 0) {
        path2.moveTo(x, y);
      } else {
        path2.lineTo(x, y);
      }
    }

    canvas.drawPath(path1, paint);
    canvas.drawPath(path2, paint..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(covariant WavePainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
