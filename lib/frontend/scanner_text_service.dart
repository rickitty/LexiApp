import 'package:camera/camera.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class ScannerResult {
  final String text;
  final int blocksCount;

  const ScannerResult({
    required this.text,
    required this.blocksCount,
  });
}

class ScannerTextService {
  final TextRecognizer _recognizer;

  /// MLKit scripts: latin/chinese/devanagari/japanese/korean
  ScannerTextService({TextRecognitionScript script = TextRecognitionScript.latin})
      : _recognizer = TextRecognizer(script: script);

  Future<ScannerResult> recognizeFromXFile(XFile file) async {
    final inputImage = InputImage.fromFilePath(file.path);

    final recognized = await _recognizer.processImage(inputImage);
    final text = recognized.text.trim();

    return ScannerResult(
      text: text,
      blocksCount: recognized.blocks.length,
    );
  }

  Future<void> dispose() async {
    await _recognizer.close();
  }
}
