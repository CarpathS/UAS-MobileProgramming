import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:sleepy_pandas/data/detailprofile.dart';
import 'package:sleepy_pandas/Page/homepage.dart';
import 'package:sleepy_pandas/Page/sleep.dart';
import 'package:sleepy_pandas/splashscreen.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  void _go(BuildContext context, int index) {
    if (index == 2) return; 
    final page = (index == 0) ? const HomePage() : const SleepPage();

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

  Future<void> _logout(BuildContext context) async {
    final box = Hive.box('userBox');

    final avatarPath = box.get('avatarPath') as String?;
    if (avatarPath != null && avatarPath.trim().isNotEmpty) {
      final f = File(avatarPath);
      if (await f.exists()) {
        await f.delete();
      }
    }

    await box.clear();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const SplashScreen()),
      (route) => false,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Berhasil logout & data direset",
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF009090),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF2A2C52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Logout?",
          style: GoogleFonts.urbanist(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          "Semua data profil akan dihapus dan kamu harus mengisi ulang.",
          style: GoogleFonts.urbanist(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Batal",
              style: GoogleFonts.urbanist(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _logout(context);
            },
            child: Text(
              "Logout",
              style: GoogleFonts.urbanist(
                color: Colors.redAccent,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF20223F),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 2,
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
            children: [
              const SizedBox(height: 16),

              CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white12,
                backgroundImage: const AssetImage(
                  "assets/images/avatardefault.png",
                ),
              ),

              const SizedBox(height: 18),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2C52),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Untuk hasil analisa yang lebih baik, akurat, dan\n"
                      "bermanfaat. Profil tidur hanya bisa diakses\n"
                      "setelah kamu melakukan pelacakan tidur paling\n"
                      "tidak 30 hari.",
                      style: GoogleFonts.urbanist(
                        color: Colors.white70,
                        fontSize: 14,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),

                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        height: 36,
                        child: ElevatedButton(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF009090),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                          ),
                          child: Text(
                            "Lihat profil tidur",
                            style: GoogleFonts.urbanist(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // ===== List menu (3 item) =====
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2C52),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _menuItem(
                      context,
                      icon: Icons.person_outline_rounded,
                      title: "Detil profil",
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ProfileDetailPage(),
                          ),
                        );
                      },
                      isFirst: true,
                    ),
                    _divider(),
                    _menuItem(
                      context,
                      icon: Icons.description_outlined,
                      title: "Terms & Conditions",
                      onTap: () {},
                    ),
                    _divider(),
                    _menuItem(
                      context,
                      icon: Icons.edit_outlined,
                      title: "Feedback",
                      onTap: () {},
                      isLast: true,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // ===== Logout button =====
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: () => _confirmLogout(context), // ✅ pakai confirm
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    "Logout",
                    style: GoogleFonts.urbanist(
                      color: const Color(0xFF009090),
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),

              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider() =>
      const Divider(height: 1, thickness: 1, color: Colors.white12);

  Widget _menuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.vertical(
        top: isFirst ? const Radius.circular(16) : Radius.zero,
        bottom: isLast ? const Radius.circular(16) : Radius.zero,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: Colors.white70, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.urbanist(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white54),
          ],
        ),
      ),
    );
  }
}
