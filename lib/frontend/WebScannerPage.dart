import 'package:flutter/material.dart';
import 'package:LexiApp/backend/mongoDB.dart';
import 'package:LexiApp/frontend/ReadingPage.dart';

class WebScannerPage extends StatefulWidget {
  const WebScannerPage({super.key});

  @override
  State<WebScannerPage> createState() => _WebScannerPageState();
}

class _WebScannerPageState extends State<WebScannerPage> {
  final _controller = TextEditingController();
  bool _loading = false;
  String _result = "";

  Future<void> _scan() async {
    final url = _controller.text.trim();
    if (url.isEmpty) return;

    setState(() {
      _loading = true;
      _result = "";
    });

    final r = await Database.scanWeb(url);

    if (!mounted) return;
    setState(() => _loading = false);

    if (!r.ok) {
      setState(() => _result = r.message ?? "Қате");
      return;
    }

    final text = (r.text ?? "").trim();
    if (text.isEmpty) {
      setState(() => _result = "Мәтін табылмады");
      return;
    }

    setState(() => _result = text);

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReadingPage(text: text)),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Веб-парақша")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: "Сілтемені енгізіңіз",
                suffixIcon: IconButton(
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  onPressed: _loading ? null : _scan,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(child: SingleChildScrollView(child: Text(_result))),
          ],
        ),
      ),
    );
  }
}
