import 'dart:io';

import 'package:LexiApp/backend/mongoDB.dart';
import 'package:LexiApp/frontend/ReadingPage.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:permission_handler/permission_handler.dart';

import 'scanner_text_service.dart';

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  CameraController? _controller;
  Future<void>? _initFuture;

  final _ocr = ScannerTextService(script: TextRecognitionScript.latin);

  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    setState(() {
      _error = null;
      _initFuture = null;
      _controller = null;
    });

    final status = await Permission.camera.request();
    if (!mounted) return;

    if (!status.isGranted) {
      setState(() => _error = "Камераға рұқсат берілмеді");
      return;
    }

    final cameras = await availableCameras();
    if (!mounted) return;

    if (cameras.isEmpty) {
      setState(() => _error = "Камера табылмады");
      return;
    }

    final camera = cameras.first;
    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    final f = controller.initialize();

    setState(() {
      _controller = controller;
      _initFuture = f;
    });

    try {
      await f;
      if (!mounted) return;
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = "Камера іске қосылмады: $e");
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _ocr.dispose();
    super.dispose();
  }

  Future<void> _captureAndRead() async {
    if (_busy) return;

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      
       if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await controller.setFocusMode(FocusMode.auto);
      } catch (_) {}
    }

    final photo = await controller.takePicture();

      // 1) OCR
      final result = await _ocr.recognizeFromXFile(photo);
      final recognizedText = result.text.trim();

      if (!mounted) return;

      if (recognizedText.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Мәтін табылмады. Жарықты күшейтіңіз.")),
        );
        return;
      }

      // 2) Save to backend as "scan"
      final r = await Database.saveReadingScan(
        recognizedText,
        title: "Сканер",
      );
      if (!mounted) return;

      if (!r.ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(r.message ?? "Сақталмады")),
        );
        return;
      }

      // 3) Open reading page
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ReadingPage(text: recognizedText)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = "Сканерлеу қатесі: $e");
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final initFuture = _initFuture;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Сканнер"),
        actions: [
          IconButton(
            onPressed: _busy ? null : _initCamera,
            icon: const Icon(Icons.refresh),
          )
        ],
      ),
      body: _error != null
          ? _ErrorView(message: _error!, onRetry: _initCamera)
          : (controller == null || initFuture == null)
              ? const Center(child: CircularProgressIndicator())
              : FutureBuilder<void>(
                  future: initFuture,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return Stack(
                      children: [
                        Positioned.fill(child: CameraPreview(controller)),

                        Align(
                          alignment: Alignment.center,
                          child: Container(
                            width: MediaQuery.of(context).size.width * 0.82,
                            height: MediaQuery.of(context).size.height * 0.46,
                            decoration: BoxDecoration(
                              border: Border.all(width: 2, color: Colors.white),
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),

                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 24,
                          child: ElevatedButton.icon(
                            onPressed: _busy ? null : _captureAndRead,
                            icon: _busy
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.document_scanner),
                            label: Text(_busy ? "Оқып жатыр..." : "Сканерлеу"),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text("Қайта көру"),
            ),
          ],
        ),
      ),
    );
  }
}
