import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:LexiApp/backend/mongoDB.dart';
import 'Login.dart';
import 'theme_controller.dart';

class MyProfile extends StatefulWidget {
  const MyProfile({super.key});

  @override
  State<MyProfile> createState() => _MyProfileState();
}

class _MyProfileState extends State<MyProfile> {
  bool loading = true;
  String? error;

  Map<String, dynamic>? user;
  Map<String, dynamic>? stats;

  String fontSize = "medium";
  String theme = "light";
  double ttsRate = 1.0;
  bool autoSave = true;

  bool saving = false;

  final _usernameCtrl = TextEditingController();

  static const Color pink = Color(0xFFC11C84);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    super.dispose();
  }

  int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? "") ?? 0;
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });

    final r = await Database.getMe();
    if (!mounted) return;

    if (!r.ok) {
      setState(() {
        loading = false;
        error = r.message ?? "Қате";
      });
      return;
    }

    final s = r.settings ?? {};
    setState(() {
      user = r.user;
      stats = r.stats;

      _usernameCtrl.text = (r.user?['username'] ?? '').toString();

      fontSize = (s['fontSize'] ?? 'medium').toString();
      theme = (s['theme'] ?? 'light').toString();

      ttsRate = (s['ttsRate'] is num) ? (s['ttsRate'] as num).toDouble() : 1.0;
      autoSave = (s['autoSave'] is bool) ? s['autoSave'] as bool : true;

      loading = false;
    });

    await ThemeController.instance.setFromString(theme, persist: true);
  }

  Future<void> _saveSettings() async {
    if (saving) return;
    setState(() => saving = true);

    final r = await Database.updateSettings(
      fontSize: fontSize,
      theme: theme,
      ttsRate: ttsRate,
      autoSave: autoSave,
    );

    if (!mounted) return;
    setState(() => saving = false);

    if (!r.ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(r.message ?? "Сақталмады")));
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Сақталды ✅")));
  }

  Future<void> _saveUsername() async {
    final newName = _usernameCtrl.text.trim();
    if (newName.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Username кемінде 3 таңба болсын")),
      );
      return;
    }

    setState(() => saving = true);
    final r = await Database.updateUsername(newName);
    if (!mounted) return;

    setState(() => saving = false);

    if (!r.ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(r.message ?? "Сақталмады")));
      return;
    }

    setState(() => user = r.user);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Username жаңартылды ✅")));
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const Login()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = theme == 'dark';

    final bg = isDark ? Colors.black : const Color(0xFFFFF0F6);
    final card = isDark ? const Color(0xFF151515) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final subText = isDark ? Colors.white70 : Colors.black54;

    final texts = _asInt(stats?['texts']);
    final files = _asInt(stats?['files']);
    final scans = _asInt(stats?['scans']);
    final web = _asInt(stats?['web']);
    final total = texts + files + scans + web;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text("Профиль"),
        backgroundColor: bg,
        foregroundColor: textColor,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
              child: Text(error!, style: TextStyle(color: textColor)),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ACCOUNT + STATS + LOGOUT in one card
                Card(
                  color: card,
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: pink.withOpacity(
                                isDark ? 0.25 : 0.15,
                              ),
                              child: const Icon(Icons.person, color: pink),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  TextField(
                                    controller: _usernameCtrl,
                                    style: TextStyle(
                                      color: textColor,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: "username",
                                      hintStyle: TextStyle(color: subText),
                                      border: InputBorder.none,
                                    ),
                                  ),
                                  Text(
                                    (user?['email'] ?? '—').toString(),
                                    style: TextStyle(color: subText),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: saving ? null : _saveUsername,
                              icon: const Icon(Icons.save, color: pink),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),
                        Divider(
                          color: isDark ? Colors.white12 : Colors.black12,
                        ),

                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "Статистика",
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        Row(
                          children: [
                            DonutChart(
                              values: [texts, files, scans, web],
                              colors: const [
                                Color(0xFFC11C84), // texts
                                Color(
                                  0xFF59D0D6,
                                ), // files (бирюзовый как на примере)
                                Color(0xFFFFB43B), // scans (оранжевый)
                                Color(0xFF6A5CFF), // web (фиолетовый)
                              ],
                              emptyRingColor: isDark
                                  ? Colors.white12
                                  : Colors.black12,
                              centerText: "$total",
                              centerTextColor: textColor,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _legendRow(
                                    const Color(0xFFC11C84),
                                    "Мәтіндер",
                                    texts,
                                    textColor,
                                  ),
                                  _legendRow(
                                    const Color(0xFF59D0D6),
                                    "Файлдар",
                                    files,
                                    textColor,
                                  ),
                                  _legendRow(
                                    const Color(0xFFFFB43B),
                                    "Сканер",
                                    scans,
                                    textColor,
                                  ),
                                  _legendRow(
                                    const Color(0xFF6A5CFF),
                                    "Web",
                                    web,
                                    textColor,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),
                        Divider(
                          color: isDark ? Colors.white12 : Colors.black12,
                        ),

                        // Logout inside card bottom
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _logout,
                            icon: const Icon(Icons.logout),
                            label: const Text("Шығу (Logout)"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: pink,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // SETTINGS card
                Card(
                  color: card,
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Настройки",
                          style: TextStyle(
                            color: textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),

                        DropdownButtonFormField<String>(
                          value: fontSize,
                          dropdownColor: card,
                          items: const [
                            DropdownMenuItem(
                              value: 'small',
                              child: Text("Шрифт: кіші"),
                            ),
                            DropdownMenuItem(
                              value: 'medium',
                              child: Text("Шрифт: орта"),
                            ),
                            DropdownMenuItem(
                              value: 'large',
                              child: Text("Шрифт: үлкен"),
                            ),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => fontSize = v);
                            _saveSettings();
                          },
                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            isDense: true,
                            labelText: "Font size",
                            labelStyle: TextStyle(color: subText),
                          ),
                          style: TextStyle(color: textColor),
                        ),
                        const SizedBox(height: 12),

                        DropdownButtonFormField<String>(
                          value: theme,
                          dropdownColor: card,
                          items: const [
                            DropdownMenuItem(
                              value: 'light',
                              child: Text("Тема: Light"),
                            ),
                            DropdownMenuItem(
                              value: 'dark',
                              child: Text("Тема: Dark"),
                            ),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() => theme = v);
                            ThemeController.instance.setFromString(
                              v,
                              persist: true,
                            );

                            _saveSettings();
                          },

                          decoration: InputDecoration(
                            border: const OutlineInputBorder(),
                            isDense: true,
                            labelText: "Theme",
                            labelStyle: TextStyle(color: subText),
                          ),
                          style: TextStyle(color: textColor),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                "Скорость озвучки",
                                style: TextStyle(color: textColor),
                              ),
                            ),
                            Text(
                              ttsRate.toStringAsFixed(1),
                              style: TextStyle(color: textColor),
                            ),
                          ],
                        ),
                        Slider(
                          value: ttsRate.clamp(0.6, 1.6),
                          min: 0.6,
                          max: 1.6,
                          divisions: 10,
                          activeColor: pink,
                          onChanged: (v) => setState(() => ttsRate = v),
                          onChangeEnd: (_) => _saveSettings(),
                        ),

                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            "Автосохранение сканов/файлов",
                            style: TextStyle(color: textColor),
                          ),
                          value: autoSave,
                          activeColor: pink,
                          onChanged: (v) {
                            setState(() => autoSave = v);
                            _saveSettings();
                          },
                        ),

                        if (saving)
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: LinearProgressIndicator(),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _legendRow(Color c, String label, int value, Color textColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label, style: TextStyle(color: textColor)),
          ),
          Text(
            "$value",
            style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

// Donut chart
class DonutChart extends StatelessWidget {
  final List<int> values;
  final List<Color> colors;
  final Color emptyRingColor;
  final String centerText;
  final Color centerTextColor;

  const DonutChart({
    super.key,
    required this.values,
    required this.colors,
    required this.emptyRingColor,
    required this.centerText,
    required this.centerTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      height: 140,
      child: CustomPaint(
        painter: _DonutPainter(
          values: values.map((e) => e.toDouble()).toList(),
          colors: colors,
          emptyRingColor: emptyRingColor,
        ),
        child: Center(
          child: Text(
            centerText,
            style: TextStyle(
              color: centerTextColor,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final Color emptyRingColor;

  _DonutPainter({
    required this.values,
    required this.colors,
    required this.emptyRingColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 6;

    final strokeWidth = 18.0;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    if (total <= 0.0001) {
      paint.color = emptyRingColor;
      canvas.drawCircle(center, radius, paint);
      return;
    }

    double start = -1.5708; // -90deg
    const gap = 0.10; // gap between segments (like your screenshot)

    for (int i = 0; i < values.length; i++) {
      final v = values[i];
      if (v <= 0) continue;

      final sweep = (v / total) * 6.28318;
      final drawSweep = (sweep - gap).clamp(0.0, sweep);

      paint.color = colors[i % colors.length];
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        drawSweep,
        false,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.colors != colors ||
        oldDelegate.emptyRingColor != emptyRingColor;
  }
}
