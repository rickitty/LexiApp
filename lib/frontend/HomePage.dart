import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:LexiApp/backend/mongoDB.dart';
import 'Login.dart';
import 'ReadingPage.dart';
import 'WebScannerPage.dart';
import 'ScannerPage.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List recent = [];
  bool loadingRecent = false;

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  Future<void> _loadRecent() async {
    setState(() => loadingRecent = true);

    final r = await Database.getRecentReading();
    if (!mounted) return;

    setState(() {
      recent = r.ok ? r.items : [];
      loadingRecent = false;
    });

    if (!r.ok && r.message != null && r.message!.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(r.message!)),
      );
    }
  }

//   Future<void> _logout() async {
//     final prefs = await SharedPreferences.getInstance();
// await prefs.remove('token');
//     if (!mounted) return;
//     Navigator.pushReplacement(
//       context,
//       MaterialPageRoute(builder: (_) => const Login()),
//     );
//   }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textMain = Theme.of(context).colorScheme.onSurface;
    final subText = isDark ? Colors.white70 : Colors.black54;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        title: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                "https://i.ibb.co.com/sJXjDZcC/lexi-removebg-preview.png",
                height: 90,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.pink),
            onPressed: _loadRecent,
          ),
      //     IconButton(
      //       icon: const Icon(Icons.logout, color: Colors.pink),
      //       onPressed: _logout,
      //     ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildButton(
                  context: context,
                  icon: Icons.play_circle_fill_rounded,
                  text: "Мәтін енгізу",
                  onTap: () => _openTextInput(context),
                ),
                _buildButton(
                  context: context,
                  icon: Icons.file_open_rounded,
                  text: "Жаңа файл қосу",
                  onTap: () => _openFileOptions(context),
                ),
              ],
            ),
            const SizedBox(height: 35),
            Text(
              "Жақында оқылғандар",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: textMain, // было фиксированное бордовое
              ),
            ),
            const SizedBox(height: 12),

            if (loadingRecent)
              const Center(child: CircularProgressIndicator())
            else if (recent.isEmpty)
              Text(
                "Әзірше сақталған мәтін/файл жоқ",
                style: TextStyle(color: subText),
              )
            else
              ...recent.map((item) {
                final type = (item['type'] ?? 'text').toString();
                final title = (item['title'] ?? '').toString();
                final text = (item['text'] ?? '').toString();
                final createdAt = (item['createdAt'] ?? '').toString();

                final icon = type == 'file'
                    ? Icons.picture_as_pdf_rounded
                    : type == 'scan'
                        ? Icons.document_scanner
                        : type == 'text'
                            ? Icons.text_fields
                            : type == 'web'
                                ? Icons.language
                                : Icons.description_rounded;

                return InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ReadingPage(text: text)),
                    );
                  },
                  child: _buildRecentItem(context, title.isEmpty ? 'no name' : title, createdAt, icon),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildButton({
    required BuildContext context,
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    final cardColor = Theme.of(context).cardColor;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          color: cardColor, // было Colors.white
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.pink.shade100.withOpacity(0.18),
              blurRadius: 12,
              offset: const Offset(2, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          child: Column(
            children: [
              Icon(icon, size: 40, color: Colors.pink.shade400),
              const SizedBox(height: 8),
              Text(
                text,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.pink.shade400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentItem(BuildContext context, String title, String subtitle, IconData icon) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subText = isDark ? Colors.white70 : Colors.black54;

    return Card(
      // не задаём color вручную — берётся из cardTheme
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.pink.shade100.withOpacity(isDark ? 0.25 : 1.0),
          child: Icon(icon, color: Colors.pink.shade500),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: subText, fontSize: 13),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      ),
    );
  }

  void _openTextInput(BuildContext context) {
    final parentContext = context;
    final controller = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: parentContext,
      isScrollControlled: true,
      // НЕ задаём backgroundColor вручную — берётся из bottomSheetTheme
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Мәтін еңгізу",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                maxLines: 12,
                decoration: InputDecoration(
                  hintText: "Жазыңыз немесе қойыңыз...",
                  filled: true,
                  fillColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFFFE0ED),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pink,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () async {
                  final text = controller.text.trim();

                  if (text.isEmpty) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(parentContext).showSnackBar(
                      const SnackBar(content: Text("Мәтін еңгізілмеген")),
                    );
                    return;
                  }

                  final r = await Database.saveReadingText(text);
                  if (!mounted) return;

                  if (!r.ok) {
                    ScaffoldMessenger.of(parentContext).showSnackBar(
                      SnackBar(content: Text(r.message ?? "Сақталмады")),
                    );
                    return;
                  }
                  Navigator.of(sheetContext).pop();

                  await Future.delayed(const Duration(milliseconds: 50));
                  if (!mounted) return;

                  await _loadRecent();
                  if (!mounted) return;

                  Navigator.push(
                    parentContext,
                    MaterialPageRoute(builder: (_) => ReadingPage(text: text)),
                  );
                },
                child: const Text("Оқу"),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  void _openFileOptions(BuildContext context) {
    final parentContext = context;

    showModalBottomSheet(
      context: parentContext,
      // НЕ задаём backgroundColor вручную — берётся из bottomSheetTheme
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Жаңа файл қосу",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              _buildOption(parentContext, sheetContext, Icons.language, "Веб-парақша", const WebScannerPage()),
              _buildOption(
                parentContext,
                sheetContext,
                Icons.insert_drive_file,
                "Файл таңдау (PDF/DOCX)",
                null,
                isFilePicker: true,
              ),
              _buildOption(parentContext, sheetContext, Icons.document_scanner, "Сканнерлеу", const ScannerPage()),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOption(
    BuildContext parentContext,
    BuildContext sheetContext,
    IconData icon,
    String text,
    Widget? page, {
    bool isFilePicker = false,
  }) {
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(icon, color: Colors.pink.shade400),
      title: Text(text, style: const TextStyle(fontSize: 16)),
      onTap: () async {
        Navigator.of(sheetContext).pop();

        if (isFilePicker) {
          final result = await FilePicker.platform.pickFiles(
            type: FileType.custom,
            allowedExtensions: ['pdf', 'docx'],
            withData: true,
          );
          if (result == null) return;

          final file = result.files.single;
          final bytes = file.bytes;
          final name = file.name;

          if (bytes == null) {
            ScaffoldMessenger.of(parentContext).showSnackBar(
              const SnackBar(content: Text("Файл оқылмады (bytes жоқ)")),
            );
            return;
          }

          final r = await Database.uploadFileForReading(bytes: bytes, filename: name);

          if (!r.ok) {
            ScaffoldMessenger.of(parentContext).showSnackBar(
              SnackBar(content: Text(r.message ?? "Қате")),
            );
          }

          final extracted = (r.text ?? '').trim();
          if (extracted.isEmpty) {
            ScaffoldMessenger.of(parentContext).showSnackBar(
              const SnackBar(content: Text("Файлдан мәтін табылмады")),
            );
            return;
          }

          await _loadRecent();
          if (!mounted) return;

          Navigator.push(
            parentContext,
            MaterialPageRoute(builder: (_) => ReadingPage(text: extracted)),
          );
          return;
        }

        if (page != null) {
          Navigator.push(parentContext, MaterialPageRoute(builder: (_) => page));
        }
      },
    );
  }
}
