import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive/hive.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ProfileDetailPage extends StatefulWidget {
  const ProfileDetailPage({super.key});

  @override
  State<ProfileDetailPage> createState() => _ProfileDetailPageState();
}

class _ProfileDetailPageState extends State<ProfileDetailPage> {
  late final Box _box;

  final _nameC = TextEditingController();
  final _emailC = TextEditingController();

  String _genderText = "Pria";
  DateTime? _birthDate;
  int _height = 165;
  int _weight = 55;

  final String _defaultAvatarAsset = "assets/images/avatardefault.png";
  String? _avatarPath;

  @override
  void initState() {
    super.initState();
    _box = Hive.box('userBox');
    _load();
  }

  void _load() {
    final name = _box.get('name') as String?;
    final email = _box.get('email') as String?;
    final gender = _box.get('gender') as String?;
    final birthMs = _box.get('birthDateMs') as int?;
    final height = _box.get('heightCm') as int?;
    final weight = _box.get('weightKg') as int?;
    final avatarPath = _box.get('avatarPath') as String?;

    _nameC.text = name ?? "";
    _emailC.text = email ?? "";

    _genderText = (gender == null || gender.trim().isEmpty) ? "Pria" : gender;

    if (birthMs != null) {
      _birthDate = DateTime.fromMillisecondsSinceEpoch(birthMs);
    }

    _height = (height ?? 165).clamp(80, 230);
    _weight = (weight ?? 55).clamp(20, 200);


    if (avatarPath != null && avatarPath.trim().isNotEmpty) {
      final f = File(avatarPath);
      if (f.existsSync()) {
        _avatarPath = avatarPath;
      } else {
        _avatarPath = null;
        _box.delete('avatarPath');
      }
    } else {
      _avatarPath = null;
    }

    setState(() {});
  }

  Future<void> _save() async {
    await _box.put('name', _nameC.text.trim());
    await _box.put('gender', _genderText);
    await _box.put('birthDateMs', _birthDate?.millisecondsSinceEpoch);
    await _box.put('heightCm', _height);
    await _box.put('weightKg', _weight);

    if (_avatarPath == null) {
      await _box.delete('avatarPath');
    } else {
      await _box.put('avatarPath', _avatarPath);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Data berhasil disimpan",
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF009090),
      ),
    );
  }

  Future<void> _openAvatarMenu() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1F2242),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),

                _sheetTile(
                  icon: Icons.photo_library_rounded,
                  title: "Ganti foto",
                  onTap: () async {
                    Navigator.pop(context);
                    await _pickAvatar();
                  },
                ),

                _sheetTile(
                  icon: Icons.delete_outline_rounded,
                  title: "Hapus foto",
                  danger: true,
                  onTap: () async {
                    Navigator.pop(context);
                    await _removeAvatar();
                  },
                ),

                const SizedBox(height: 6),

                _sheetTile(
                  icon: Icons.close_rounded,
                  title: "Tutup",
                  onTap: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();

    final XFile? picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (picked == null) return;

    final dir = await getApplicationDocumentsDirectory();
    final ext = p.extension(picked.path).isEmpty
        ? ".jpg"
        : p.extension(picked.path);
    final fileName = "avatar_${DateTime.now().millisecondsSinceEpoch}$ext";
    final savedPath = p.join(dir.path, fileName);

    final savedFile = await File(picked.path).copy(savedPath);

    setState(() => _avatarPath = savedFile.path);

    await _box.put('avatarPath', savedFile.path);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Foto profil diperbarui",
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF009090),
      ),
    );
  }

  Future<void> _removeAvatar() async {
    final path = _avatarPath;
    if (path != null) {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    }

    setState(() => _avatarPath = null);
    await _box.delete('avatarPath');

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Foto profil dihapus",
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF009090),
      ),
    );
  }

  Widget _sheetTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Row(
          children: [
            Icon(
              icon,
              color: danger ? Colors.redAccent : Colors.white70,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.urbanist(
                  color: danger ? Colors.redAccent : Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openGenderPicker() async {
    final options = ["Pria", "Wanita"];
    String temp = _genderText;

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
            height: 300,
            child: Column(
              children: [
                _sheetHeader(
                  title: "Gender",
                  onDone: () {
                    setState(() => _genderText = temp);
                    Navigator.pop(context);
                  },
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
                      CupertinoPicker(
                        itemExtent: 42,
                        scrollController: FixedExtentScrollController(
                          initialItem: options.indexOf(_genderText),
                        ),
                        onSelectedItemChanged: (i) => temp = options[i],
                        children: options
                            .map(
                              (t) => Center(
                                child: Text(
                                  t,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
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

  Future<void> _openBirthDatePicker() async {
    final now = DateTime.now();

    int day = _birthDate?.day ?? 1;
    int month = _birthDate?.month ?? 1;
    int year = _birthDate?.year ?? 2000;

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
                _sheetHeader(
                  title: "Date of birth",
                  onDone: () {
                    final maxDay = daysInMonth(year, month);
                    if (day > maxDay) day = maxDay;
                    setState(() => _birthDate = DateTime(year, month, day));
                    Navigator.pop(context);
                  },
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
                              itemExtent: 42,
                              scrollController: FixedExtentScrollController(
                                initialItem: day - 1,
                              ),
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
                              itemExtent: 42,
                              scrollController: FixedExtentScrollController(
                                initialItem: month - 1,
                              ),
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
                              itemExtent: 42,
                              scrollController: FixedExtentScrollController(
                                initialItem: year - 1900,
                              ),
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
    int temp = _height.clamp(minH, maxH);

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
                _sheetHeader(
                  title: "Height",
                  onDone: () {
                    setState(() => _height = temp);
                    Navigator.pop(context);
                  },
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
                              itemExtent: 42,
                              scrollController: FixedExtentScrollController(
                                initialItem: temp - minH,
                              ),
                              onSelectedItemChanged: (i) => temp = minH + i,
                              children: List.generate(
                                (maxH - minH + 1),
                                (i) => Center(
                                  child: Text(
                                    (minH + i).toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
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
    int temp = _weight.clamp(minW, maxW);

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
                _sheetHeader(
                  title: "Weight",
                  onDone: () {
                    setState(() => _weight = temp);
                    Navigator.pop(context);
                  },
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
                              itemExtent: 42,
                              scrollController: FixedExtentScrollController(
                                initialItem: temp - minW,
                              ),
                              onSelectedItemChanged: (i) => temp = minW + i,
                              children: List.generate(
                                (maxW - minW + 1),
                                (i) => Center(
                                  child: Text(
                                    (minW + i).toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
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

  Widget _sheetHeader({required String title, required VoidCallback onDone}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
            title,
            style: GoogleFonts.urbanist(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          TextButton(
            onPressed: onDone,
            child: Text(
              "Selesai",
              style: GoogleFonts.urbanist(
                color: const Color(0xFF00B9B9),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _fmtBirth(DateTime? d) {
    if (d == null) return "-";
    const months = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];
    final dd = d.day.toString().padLeft(2, '0');
    return "$dd ${months[d.month - 1]} ${d.year}";
  }

  @override
  void dispose() {
    _nameC.dispose();
    _emailC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider avatarProvider;
    if (_avatarPath != null && File(_avatarPath!).existsSync()) {
      avatarProvider = FileImage(File(_avatarPath!));
    } else {
      avatarProvider = AssetImage(_defaultAvatarAsset);
    }

    return Scaffold(
      backgroundColor: const Color(0xFF20223F),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),

              Center(
                child: InkWell(
                  onTap: _openAvatarMenu,
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24, width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.white12,
                      backgroundImage: avatarProvider,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),
              Center(
                child: Text(
                  "Tap untuk ubah foto",
                  style: GoogleFonts.urbanist(
                    color: Colors.white54,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 22),

              _label("Nama"),
              const SizedBox(height: 8),
              _editField(
                controller: _nameC,
                hint: "Nama kamu",
                leading: Icons.person_outline_rounded,
                trailingEdit: true,
              ),

              const SizedBox(height: 16),

              _label("Email (tidak bisa diubah)"),
              const SizedBox(height: 8),
              _editField(
                controller: _emailC,
                hint: "email@domain.com",
                leading: Icons.mail_outline_rounded,
                trailingEdit: false,
                keyboardType: TextInputType.emailAddress,
                readOnly: true,
                enabled: false,
                showLock: true,
              ),

              const SizedBox(height: 16),

              _label("Gender"),
              const SizedBox(height: 8),
              _tapField(
                leading: Icons.male_rounded,
                value: _genderText,
                onTap: _openGenderPicker,
              ),

              const SizedBox(height: 16),

              _label("Date of birth"),
              const SizedBox(height: 8),
              _tapField(
                leading: Icons.calendar_today_rounded,
                value: _fmtBirth(_birthDate),
                onTap: _openBirthDatePicker,
              ),

              const SizedBox(height: 16),

              _label("Height"),
              const SizedBox(height: 8),
              _tapField(
                leading: Icons.square_rounded,
                value: "$_height Cm",
                onTap: _openHeightPicker,
              ),

              const SizedBox(height: 16),

              _label("Weight"),
              const SizedBox(height: 8),
              _tapField(
                leading: Icons.square_rounded,
                value: "$_weight Kg",
                onTap: _openWeightPicker,
              ),

              const SizedBox(height: 22),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF009090),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    "Save",
                    style: GoogleFonts.urbanist(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _label(String text) {
    return Text(
      text,
      style: GoogleFonts.urbanist(
        color: Colors.white70,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _cardBase({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2C52),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  Widget _editField({
    required TextEditingController controller,
    required String hint,
    required IconData leading,
    bool trailingEdit = false,
    TextInputType? keyboardType,
    bool readOnly = false,
    bool enabled = true,
    bool showLock = false,
  }) {
    return _cardBase(
      child: Row(
        children: [
          Icon(leading, color: Colors.white70, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              readOnly: readOnly,
              enabled: enabled,
              keyboardType: keyboardType,
              style: GoogleFonts.urbanist(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: GoogleFonts.urbanist(color: Colors.white38),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (showLock) ...[
            const SizedBox(width: 10),
            const Icon(Icons.lock_rounded, color: Colors.white54, size: 18),
          ] else if (trailingEdit) ...[
            const SizedBox(width: 10),
            const Icon(Icons.edit_rounded, color: Colors.white54, size: 18),
          ],
        ],
      ),
    );
  }

  Widget _tapField({
    required IconData leading,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: _cardBase(
        child: Row(
          children: [
            Icon(leading, color: Colors.white70, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                style: GoogleFonts.urbanist(
                  color: Colors.white,
                  fontSize: 14,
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
