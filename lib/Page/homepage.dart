// lib/Page/homepage.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:sleepy_pandas/Page/sleep.dart';
import 'package:sleepy_pandas/Page/profile.dart';
import '../service/sleep_profile_api.dart';
import '../service/profiletidur.dart';

// ALFYO SANJAYA - 4182301036 :D
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Box _sleepBox;

  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _sleepBox = Hive.box('sleepBox');
  }

  void _go(BuildContext context, int index) {
    if (index == 0) return;

    final page = (index == 1) ? const SleepPage() : const ProfilePage();

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionDuration: const Duration(milliseconds: 180),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDaily = _tabIndex == 0;

    return Scaffold(
      backgroundColor: const Color(0xFF20223F),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        onTap: (i) => _go(context, i),
        backgroundColor: const Color(0xFF2A2C52),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedItemColor: const Color(0xFFFFC754),
        unselectedItemColor: Colors.white38,
        showUnselectedLabels: true,
        selectedLabelStyle: GoogleFonts.urbanist(
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: GoogleFonts.urbanist(
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_rounded),
            label: 'Jurnal Tidur',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.nights_stay_rounded),
            label: 'Sleep',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 6),

              Center(
                child: Text(
                  "Jurnal Tidur",
                  style: GoogleFonts.urbanist(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              const SizedBox(height: 18),

              _tabs(),

              const SizedBox(height: 18),

              _infoCard(),

              const SizedBox(height: 14),

              if (isDaily) ...[
                Expanded(child: _sleepEntryList()),
              ] else ...[
                const Expanded(child: SizedBox()),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabs() {
    Widget tabItem(String text, int idx) {
      final active = _tabIndex == idx;
      return InkWell(
        onTap: () => setState(() => _tabIndex = idx),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                style: GoogleFonts.urbanist(
                  color: active ? Colors.white : Colors.white70,
                  fontSize: 15,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                height: 2,
                width: 18,
                decoration: BoxDecoration(
                  color: active ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          tabItem("Daily", 0),
          tabItem("Week", 1),
          tabItem("Month", 2),
        ],
      ),
    );
  }

  Future<void> _openSleepProfile() async {
    final raw = (_sleepBox.get('logs') as List?)?.toList() ?? [];

    if (raw.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada data tidur. Coba tidur dulu 😴'),
        ),
      );
      return;
    }

    final logs = raw
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final api = SleepProfileApi('http://10.0.2.2:8000');
      final result = await api.fetchProfile(userId: 'u123', logs: logs);

      if (!mounted) return;
      Navigator.of(context).pop();

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SleepProfilePage(profile: result)),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal ambil profil: $e')));
    }
  }

  Widget _infoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2C52),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Untuk hasil analisa yang lebih baik, akurat, dan bermanfaat. "
            "Profil tidur hanya bisa diakses setelah kamu melakukan pelacakan tidur "
            "paling tidak 30 hari.",
            style: GoogleFonts.urbanist(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              height: 1.2,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              height: 34,
              child: ElevatedButton(
                onPressed: _openSleepProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF009090),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
                child: Text(
                  "Lihat profil tidur",
                  style: GoogleFonts.urbanist(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sleepEntryList() {
    return ValueListenableBuilder<Box>(
      valueListenable: _sleepBox.listenable(keys: const ['logs']),
      builder: (context, box, _) {
        final raw = (box.get('logs') as List?)?.toList() ?? [];

        if (raw.isEmpty) {
          return Center(
            child: Text(
              'Belum ada data tidur.\nCoba tidur dulu 😴',
              textAlign: TextAlign.center,
              style: GoogleFonts.urbanist(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        }

        final logs = raw
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .toList();

        logs.sort((a, b) {
          final aStart = DateTime.parse(a['start'] as String);
          final bStart = DateTime.parse(b['start'] as String);
          return bStart.compareTo(aStart);
        });

        return ListView.builder(
          padding: EdgeInsets.zero,
          itemCount: logs.length,
          itemBuilder: (context, index) {
            final log = logs[index];

            final start = DateTime.parse(log['start'] as String);
            final end = DateTime.parse(log['end'] as String);

            final minutes =
                (log['durationMinutes'] as int?) ??
                end.difference(start).inMinutes;

            final dateText = DateFormat('d MMMM yyyy').format(start);

            final timeRange =
                '${DateFormat('HH:mm').format(start)} - ${DateFormat('HH:mm').format(end)}';
            final durationText = _durationLabel(minutes);

            return Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : 12),
              child: _sleepEntryCard(
                dateText: dateText,
                duration: durationText,
                timeRange: timeRange,
              ),
            );
          },
        );
      },
    );
  }

  String _durationLabel(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h <= 0) return '$m menit';
    if (m == 0) return '$h jam';
    return '$h jam $m menit';
  }

  Widget _sleepEntryCard({
    required String dateText,
    required String duration,
    required String timeRange,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2C52),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            dateText,
            style: GoogleFonts.urbanist(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _metricLite(
                  imagePath: 'assets/images/lockicon.png',
                  title: "Durasi tidur",
                  value: duration,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _metricLite(
                  imagePath: 'assets/images/staricon.png',
                  title: "Waktu tidur",
                  value: timeRange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricLite({
    required String imagePath,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(imagePath, width: 20, height: 20, fit: BoxFit.contain),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.urbanist(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.urbanist(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
