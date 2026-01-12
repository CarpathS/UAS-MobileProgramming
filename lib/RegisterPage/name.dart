import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:sleepy_pandas/Page/homepage.dart';

class NamePage extends StatefulWidget {
  const NamePage({super.key});

  @override
  State<NamePage> createState() => _NamePageState();
}

//ALFYO SANJAYA - 4182301036 :D
class _NamePageState extends State<NamePage> {
  int currentStep = 0;

  final nameController = TextEditingController();
  String? gender;
  DateTime? birthDate;
  final heightController = TextEditingController();
  final weightController = TextEditingController();

  Timer? _autoNextTimer;
  bool _isAdvancing = false;

  late final Box _userBox;

  @override
  void initState() {
    super.initState();

    _userBox = Hive.box('userBox');

    _loadFromHive();

    nameController.addListener(() {
      if (currentStep != 0) return;
      final v = nameController.text.trim();
      if (v.isEmpty) return;
      _scheduleAutoNext(seconds: 1);
    });
  }

  void _loadFromHive() {
    final savedName = _userBox.get('name') as String?;
    final savedGender = _userBox.get('gender') as String?;
    final savedBirthMs = _userBox.get('birthDateMs') as int?;
    final savedHeight = _userBox.get('heightCm') as int?;
    final savedWeight = _userBox.get('weightKg') as int?;

    if (savedName != null && savedName.trim().isNotEmpty) {
      nameController.text = savedName;
    }

    gender = savedGender;

    if (savedBirthMs != null) {
      birthDate = DateTime.fromMillisecondsSinceEpoch(savedBirthMs);
    }

    heightController.text = (savedHeight ?? 165).toString();
    weightController.text = (savedWeight ?? 55).toString();
  }

  Future<void> _saveToHive() async {
    await _userBox.put('name', nameController.text.trim());
    await _userBox.put('gender', gender);

    await _userBox.put('birthDateMs', birthDate?.millisecondsSinceEpoch);

    final h = int.tryParse(heightController.text.trim());
    final w = int.tryParse(weightController.text.trim());
    await _userBox.put('heightCm', h);
    await _userBox.put('weightKg', w);
  }

  @override
  void dispose() {
    _autoNextTimer?.cancel();
    nameController.dispose();
    heightController.dispose();
    weightController.dispose();
    super.dispose();
  }

  void _cancelAutoNext() {
    _autoNextTimer?.cancel();
    _autoNextTimer = null;
  }

  void _scheduleAutoNext({int seconds = 1}) {
    if (!mounted) return;
    _cancelAutoNext();
    _autoNextTimer = Timer(Duration(seconds: seconds), () {
      _goNextIfValid();
    });
  }

  void _showAlert(String message) {
    _cancelAutoNext();
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: const Color(0xFF2A2C52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Peringatan",
                  style: GoogleFonts.urbanist(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: GoogleFonts.urbanist(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      "OK",
                      style: GoogleFonts.urbanist(
                        color: const Color(0xFF00B9B9),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  bool _isStepValid(int step) {
    switch (step) {
      case 0:
        return nameController.text.trim().isNotEmpty;
      case 1:
        return gender != null;
      case 2:
        return birthDate != null;
      case 3:
        return heightController.text.trim().isNotEmpty;
      case 4:
        return weightController.text.trim().isNotEmpty;
      default:
        return false;
    }
  }

  void _goNextIfValid() {
    if (!mounted) return;
    if (_isAdvancing) return;

    if (!_isStepValid(currentStep)) {
      return;
    }

    _isAdvancing = true;

    setState(() {
      if (currentStep < 4) {
        currentStep++;
      } else {
        _showConfirmation();
      }
    });

    Future.delayed(const Duration(milliseconds: 350), () {
      _isAdvancing = false;
    });
  }

  void _showConfirmation() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF2A2C52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Konfirmasi Data",
                style: GoogleFonts.urbanist(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "~ Nama: ${nameController.text}\n"
                "~ Gender: $gender\n"
                "~ Tanggal Lahir: ${birthDate != null ? "${birthDate!.day.toString().padLeft(2, '0')}-${birthDate!.month.toString().padLeft(2, '0')}-${birthDate!.year}" : '-'}\n"
                "~ Tinggi: ${heightController.text} cm\n"
                "~ Berat: ${weightController.text} kg",
                style: GoogleFonts.urbanist(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      "Kembali",
                      style: GoogleFonts.urbanist(color: Colors.white70),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(context);

                      await _saveToHive();

                      if (!context.mounted) return;
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const HomePage()),
                      );
                    },
                    child: Text(
                      "Selesai",
                      style: GoogleFonts.urbanist(
                        color: const Color(0xFF00B9B9),
                        fontWeight: FontWeight.w600,
                      ),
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

  Future<void> _openBirthDatePicker() async {
    final now = DateTime.now();

    int day = birthDate?.day ?? 1;
    int month = birthDate?.month ?? 1;
    int year = birthDate?.year ?? 2000;

    int daysInMonth(int y, int m) {
      final nextMonth = m == 12 ? DateTime(y + 1, 1, 1) : DateTime(y, m + 1, 1);
      return nextMonth.subtract(const Duration(days: 1)).day;
    }

    await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1F2242),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) {
        return SafeArea(
          top: false,
          child: SizedBox(
            height: 340,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          "Batal",
                          style: GoogleFonts.urbanist(color: Colors.white70),
                        ),
                      ),
                      Text(
                        "Tanggal lahir",
                        style: GoogleFonts.urbanist(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final maxDay = daysInMonth(year, month);
                          if (day > maxDay) day = maxDay;

                          setState(() {
                            birthDate = DateTime(year, month, day);
                          });

                          Navigator.pop(context);

                          await _saveToHive();

                          _scheduleAutoNext(seconds: 1);
                        },
                        child: Text(
                          "Selesai",
                          style: GoogleFonts.urbanist(
                            color: const Color(0xFF00B9B9),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Colors.white12),
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 42,
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: CupertinoPicker(
                              scrollController: FixedExtentScrollController(
                                initialItem: day - 1,
                              ),
                              itemExtent: 42,
                              onSelectedItemChanged: (i) => day = i + 1,
                              children: List.generate(
                                31,
                                (i) => Center(
                                  child: Text(
                                    (i + 1).toString().padLeft(2, '0'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: CupertinoPicker(
                              scrollController: FixedExtentScrollController(
                                initialItem: month - 1,
                              ),
                              itemExtent: 42,
                              onSelectedItemChanged: (i) {
                                month = i + 1;
                                final max = daysInMonth(year, month);
                                if (day > max) day = max;
                              },
                              children: List.generate(
                                12,
                                (i) => Center(
                                  child: Text(
                                    (i + 1).toString().padLeft(2, '0'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: CupertinoPicker(
                              scrollController: FixedExtentScrollController(
                                initialItem: year - 1900,
                              ),
                              itemExtent: 42,
                              onSelectedItemChanged: (i) {
                                year = 1900 + i;
                                final max = daysInMonth(year, month);
                                if (day > max) day = max;
                              },
                              children: List.generate(
                                now.year - 1900 + 1,
                                (i) => Center(
                                  child: Text(
                                    (1900 + i).toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  Future<void> _openHeightPicker() async {
    const minH = 80;
    const maxH = 230;

    int temp = (int.tryParse(heightController.text.trim()) ?? 165).clamp(
      minH,
      maxH,
    );

    await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1F2242),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) {
        return SafeArea(
          top: false,
          child: SizedBox(
            height: 320,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          "Batal",
                          style: GoogleFonts.urbanist(color: Colors.white70),
                        ),
                      ),
                      Text(
                        "Tinggi badan",
                        style: GoogleFonts.urbanist(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          setState(
                            () => heightController.text = temp.toString(),
                          );
                          Navigator.pop(context);

                          await _saveToHive();
                          _scheduleAutoNext(seconds: 1);
                        },
                        child: Text(
                          "Selesai",
                          style: GoogleFonts.urbanist(
                            color: const Color(0xFF00B9B9),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Colors.white12),
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 42,
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 160,
                            child: CupertinoPicker(
                              scrollController: FixedExtentScrollController(
                                initialItem: temp - minH,
                              ),
                              itemExtent: 42,
                              onSelectedItemChanged: (i) => temp = minH + i,
                              children: List.generate(
                                (maxH - minH + 1),
                                (i) => Center(
                                  child: Text(
                                    (minH + i).toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            "Cm",
                            style: GoogleFonts.urbanist(
                              color: Colors.white70,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  Future<void> _openWeightPicker() async {
    const minW = 20;
    const maxW = 200;

    int temp = (int.tryParse(weightController.text.trim()) ?? 55).clamp(
      minW,
      maxW,
    );

    await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1F2242),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) {
        return SafeArea(
          top: false,
          child: SizedBox(
            height: 320,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          "Batal",
                          style: GoogleFonts.urbanist(color: Colors.white70),
                        ),
                      ),
                      Text(
                        "Berat badan",
                        style: GoogleFonts.urbanist(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          setState(
                            () => weightController.text = temp.toString(),
                          );
                          Navigator.pop(context);

                          await _saveToHive();
                          _scheduleAutoNext(seconds: 1);
                        },
                        child: Text(
                          "Selesai",
                          style: GoogleFonts.urbanist(
                            color: const Color(0xFF00B9B9),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Colors.white12),
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 42,
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 160,
                            child: CupertinoPicker(
                              scrollController: FixedExtentScrollController(
                                initialItem: temp - minW,
                              ),
                              itemExtent: 42,
                              onSelectedItemChanged: (i) => temp = minW + i,
                              children: List.generate(
                                (maxW - minW + 1),
                                (i) => Center(
                                  child: Text(
                                    (minW + i).toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            "Kg",
                            style: GoogleFonts.urbanist(
                              color: Colors.white70,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final steps = [
      _buildNameStep(),
      _buildGenderStep(),
      _buildBirthStep(),
      _buildHeightStep(),
      _buildWeightStep(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF20223F),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.1, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: steps[currentStep],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNameStep() {
    return Column(
      key: const ValueKey(0),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Selamat datang di Sleepy Panda!",
          style: GoogleFonts.urbanist(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Kita kenalan dulu yuk! Siapa nama kamu?",
          style: GoogleFonts.urbanist(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 40),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF2A2C52),
            borderRadius: BorderRadius.circular(10),
          ),
          child: TextField(
            controller: nameController,
            style: GoogleFonts.urbanist(color: Colors.white, fontSize: 14),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _scheduleAutoNext(seconds: 1),
            decoration: InputDecoration(
              hintText: "Nama kamu...",
              hintStyle: GoogleFonts.urbanist(color: Colors.white38),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGenderStep() {
    return Column(
      key: const ValueKey(1),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Hi ${nameController.text}!",
          style: GoogleFonts.urbanist(color: Colors.white, fontSize: 18),
        ),
        const SizedBox(height: 8),
        Text(
          "Pilih gender kamu agar kami bisa mengenal kamu lebih baik.",
          style: GoogleFonts.urbanist(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 40),
        _genderButton("Wanita", Icons.female),
        const SizedBox(height: 16),
        _genderButton("Pria", Icons.male),
      ],
    );
  }

  Widget _buildBirthStep() {
    return Column(
      key: const ValueKey(2),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Terima kasih!",
          style: GoogleFonts.urbanist(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Sekarang, kapan tanggal lahir kamu?",
          style: GoogleFonts.urbanist(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 40),
        GestureDetector(
          onTap: _openBirthDatePicker,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              color: const Color(0xFF2A2C52),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  birthDate == null
                      ? "Pilih tanggal lahir"
                      : "${birthDate!.day.toString().padLeft(2, '0')} - "
                            "${birthDate!.month.toString().padLeft(2, '0')} - "
                            "${birthDate!.year}",
                  style: GoogleFonts.urbanist(
                    color: birthDate == null ? Colors.white38 : Colors.white,
                    fontSize: 16,
                  ),
                ),
                const Icon(
                  Icons.calendar_today_rounded,
                  color: Colors.white54,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeightStep() {
    return Column(
      key: const ValueKey(3),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Selanjutnya,",
          style: GoogleFonts.urbanist(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Berapa tinggi badanmu?",
          style: GoogleFonts.urbanist(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 40),
        Row(
          children: [
            GestureDetector(
              onTap: _openHeightPicker,
              child: Container(
                width: 70,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2C52),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    heightController.text.trim().isEmpty
                        ? "165"
                        : heightController.text.trim(),
                    style: GoogleFonts.urbanist(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Text(
              "Cm",
              style: GoogleFonts.urbanist(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWeightStep() {
    return Column(
      key: const ValueKey(4),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Terakhir,",
          style: GoogleFonts.urbanist(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Berapa berat badanmu?",
          style: GoogleFonts.urbanist(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 40),
        Row(
          children: [
            GestureDetector(
              onTap: _openWeightPicker,
              child: Container(
                width: 70,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2C52),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    weightController.text.trim().isEmpty
                        ? "55"
                        : weightController.text.trim(),
                    style: GoogleFonts.urbanist(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Text(
              "Kg",
              style: GoogleFonts.urbanist(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _genderButton(String label, IconData icon) {
    final selected = gender == label;
    return GestureDetector(
      onTap: () async {
        setState(() => gender = label);
        await _saveToHive();
        _scheduleAutoNext(seconds: 1);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF009090) : const Color(0xFF2A2C52),
          borderRadius: BorderRadius.circular(12),
          border: selected
              ? Border.all(color: Colors.cyanAccent, width: 1.5)
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 12),
            Text(
              label,
              style: GoogleFonts.urbanist(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
