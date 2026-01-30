import 'dart:io' show Platform;
import 'package:LexiApp/backend/mongoDB.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class ReadingPage extends StatefulWidget {
  final String text;

  const ReadingPage({super.key, required this.text});

  @override
  State<ReadingPage> createState() => _ReadingPageState();
}

enum TtsState { playing, stopped, paused, continued }

class _ReadingPageState extends State<ReadingPage> {
  FlutterTts? flutterTts;

  double volume = 0.8;
  double pitch = 1.0;
  double rate = 1.0;
  double fontSize = 18;

  bool autoSave = true;
  String theme = 'light';

  TtsState ttsState = TtsState.stopped;

  bool get isAndroid => !kIsWeb && Platform.isAndroid;
  bool get isIOS => !kIsWeb && Platform.isIOS;

  bool _ttsReady = false;

  static const Color pink = Color(0xFFC11C84);

  @override
  void initState() {
    super.initState();
    _loadSettingsThenInitTts();
  }

  Future<void> _loadSettingsThenInitTts() async {
    final r = await Database.getSettings();
    if (!mounted) return;

    if (r.ok && r.settings != null) {
      final s = r.settings!;
      final font = (s['fontSize'] ?? 'medium').toString();
      final tts = (s['ttsRate'] is num)
          ? (s['ttsRate'] as num).toDouble()
          : 1.0;
      final a = (s['autoSave'] is bool) ? s['autoSave'] as bool : true;
      final th = (s['theme'] ?? 'light').toString();

      setState(() {
        fontSize = _fontSizeFromSetting(font);
        rate = tts.clamp(0.6, 1.6);
        autoSave = a;
        theme = th;
      });
    }

    await _initTts();
  }

  double _fontSizeFromSetting(String v) {
    switch (v) {
      case 'small':
        return 14;
      case 'large':
        return 25;
      default:
        return 18;
    }
  }

  Future<void> _saveTtsRateToBackend(double newRate) async {
    final fontSetting = (fontSize <= 16.5)
        ? 'small'
        : (fontSize >= 21.5 ? 'large' : 'medium');

    await Database.updateSettings(
      fontSize: fontSetting,
      theme: theme,
      ttsRate: newRate,
      autoSave: autoSave,
    );
  }

  Future<void> _initTts() async {
    final tts = FlutterTts();
    flutterTts = tts;

    await tts.awaitSpeakCompletion(true);
    await tts.setLanguage("kk-KZ");
    await tts.setSpeechRate(rate);
    await tts.setVolume(volume);
    await tts.setPitch(pitch);

    tts.setStartHandler(() {
      if (!mounted) return;
      setState(() => ttsState = TtsState.playing);
    });
    tts.setCompletionHandler(() {
      if (!mounted) return;
      setState(() => ttsState = TtsState.stopped);
    });
    tts.setPauseHandler(() {
      if (!mounted) return;
      setState(() => ttsState = TtsState.paused);
    });
    tts.setContinueHandler(() {
      if (!mounted) return;
      setState(() => ttsState = TtsState.continued);
    });
    tts.setCancelHandler(() {
      if (!mounted) return;
      setState(() => ttsState = TtsState.stopped);
    });

    if (!mounted) return;
    setState(() => _ttsReady = true);
  }

  Future<void> _speak() async {
    final tts = flutterTts;
    if (tts == null) return;

    await tts.stop();
    if (widget.text.trim().isNotEmpty) {
      await tts.setSpeechRate(rate);
      await tts.setVolume(volume);
      await tts.setPitch(pitch);
      await tts.speak(widget.text);
    }
  }

  Future<void> _pause() async {
    final tts = flutterTts;
    if (tts == null) return;
    await tts.pause();
  }

  Future<void> _stop() async {
    final tts = flutterTts;
    if (tts == null) return;
    await tts.stop();
  }

  @override
  void dispose() {
    flutterTts?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = theme == 'dark';
    final bg = isDark ? Colors.black : const Color(0xFFFFF0F6);
    final fg = isDark ? Colors.white : Colors.black87;
    final card = isDark ? const Color(0xFF2B2B2B) : Colors.white;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: const Text("Оқу парақшасы"),
        backgroundColor: bg,
        foregroundColor: fg,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    widget.text,
                    style: TextStyle(fontSize: fontSize, color: fg),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildButton(
                  Icons.play_arrow,
                  Colors.green,
                  "Оқу",
                  _ttsReady ? _speak : null,
                ),
                _buildButton(
                  Icons.pause,
                  Colors.orange,
                  "Пауза",
                  _ttsReady ? _pause : null,
                ),
                _buildButton(
                  Icons.stop,
                  Colors.red,
                  "Тоқтату",
                  _ttsReady ? _stop : null,
                ),
              ],
            ),

            const SizedBox(height: 16),

            _buildSlider(
              "Дыбыс деңгейі",
              volume,
              (v) => setState(() => volume = v),
              0.0,
              1.0,
              isDark: isDark,
            ),

            _buildSlider(
              "Жылдамдық",
              rate,
              (v) => setState(() => rate = v),
              0.6,
              1.6,
              isDark: isDark,
              onChangeEnd: (v) => _saveTtsRateToBackend(v),
            ),

            _buildSlider(
              "Дауыс биіктігі",
              pitch,
              (v) => setState(() => pitch = v),
              0.5,
              2.0,
              isDark: isDark,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButton(
    IconData icon,
    Color color,
    String label,
    VoidCallback? onPressed,
  ) {
    return Column(
      children: [
        IconButton(
          icon: Icon(icon),
          color: color,
          iconSize: 36,
          onPressed: onPressed,
        ),
        Text(label, style: TextStyle(color: color)),
      ],
    );
  }

  Widget _buildSlider(
    String label,
    double value,
    ValueChanged<double> onChanged,
    double min,
    double max, {
    ValueChanged<double>? onChangeEnd,
    required bool isDark,
  }) {
    final fg = isDark ? Colors.white : Colors.black87;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$label: ${value.toStringAsFixed(1)}",
          style: TextStyle(color: fg),
        ),
        Slider(
          value: value,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
          min: min,
          max: max,
          divisions: 10,
          activeColor: pink,
        ),
      ],
    );
  }
}
