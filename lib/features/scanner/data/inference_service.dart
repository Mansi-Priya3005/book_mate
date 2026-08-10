import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Runs on-device OCR against either a captured book-cover photo, or a
/// live camera-stream frame.
///
/// Replaces the previous MobileNetV2 tflite classifier: that model only
/// output generic ImageNet categories (e.g. "bookcase", "envelope") and
/// had no way to read a title or author off a cover. ML Kit's text
/// recognizer reads the actual printed text instead, which is then
/// resolved into real book metadata by [BookLookupService] (single-shot
/// flow) or matched live against a user's query (Find on Shelf flow).
class InferenceService {
  final TextRecognizer _recognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  bool _initialized = false;

  static const _androidRotationCompensation = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  /// Kept for API-compatibility with the previous version (main.dart
  /// calls this once at startup) — ML Kit's recognizer is ready to use
  /// immediately, so this just marks readiness rather than loading a model.
  Future<void> init() async {
    _initialized = true;
  }

  bool get isReady => _initialized;

  /// Runs OCR on a captured still image (e.g. from `CameraController.takePicture()`).
  /// Throws if [init] hasn't been called yet.
  Future<RecognizedText> recognizeFromFile(String imagePath) async {
    if (!_initialized) {
      throw StateError('InferenceService.init() must be called before use.');
    }
    final inputImage = InputImage.fromFilePath(imagePath);
    return _recognizer.processImage(inputImage);
  }

  /// Converts one raw frame from `CameraController.startImageStream()` into
  /// an ML Kit InputImage. Returns null if the frame's rotation/format
  /// can't be resolved — callers should just skip that frame rather than
  /// throw, since dropping an occasional bad frame is harmless for a live
  /// stream but throwing would kill the whole scan loop.
  ///
  /// Requires the camera to have been opened with
  /// `imageFormatGroup: ImageFormatGroup.nv21` (Android) or `.bgra8888`
  /// (iOS) — see camera_service.dart.
  InputImage? inputImageFromCameraImage({
    required CameraImage image,
    required CameraDescription camera,
    required DeviceOrientation deviceOrientation,
  }) {
    InputImageRotation? rotation;
    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(camera.sensorOrientation);
    } else if (Platform.isAndroid) {
      final base = _androidRotationCompensation[deviceOrientation];
      if (base == null) return null;
      final compensated = camera.lensDirection == CameraLensDirection.front
          ? (camera.sensorOrientation + base) % 360
          : (camera.sensorOrientation - base + 360) % 360;
      rotation = InputImageRotationValue.fromRawValue(compensated);
    }
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    final isExpectedFormat = Platform.isAndroid
        ? format == InputImageFormat.nv21
        : format == InputImageFormat.bgra8888;
    if (format == null || !isExpectedFormat) return null;

    if (image.planes.isEmpty) return null;
    final plane = image.planes.first;

    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  /// Runs OCR on an already-built InputImage (typically from
  /// [inputImageFromCameraImage]).
  Future<RecognizedText> recognizeInputImage(InputImage inputImage) {
    return _recognizer.processImage(inputImage);
  }

  /// Best-effort guess at the title/author text to search for, given a
  /// full OCR result. Book covers are hierarchical — the title is almost
  /// always the largest text on the cover — so this picks the text block(s)
  /// with the tallest average line height rather than just concatenating
  /// everything (which tends to bury the title under blurb/publisher text).
  ///
  /// Used only by the single-shot add-to-shelf flow, which assumes one
  /// cover fills the frame — not used by Find on Shelf, which matches
  /// against a user-typed query instead.
  String guessSearchQuery(RecognizedText result) {
    if (result.blocks.isEmpty) return '';

    final scored = result.blocks.map((block) {
      final heights = block.lines
          .map((l) => l.boundingBox.height)
          .where((h) => h > 0);
      final avgHeight = heights.isEmpty
          ? 0.0
          : heights.reduce((a, b) => a + b) / heights.length;
      return (block: block, avgHeight: avgHeight);
    }).toList()
      ..sort((a, b) => b.avgHeight.compareTo(a.avgHeight));

    // Take the top 2 blocks by text size — usually covers title + subtitle,
    // or title + author if they're rendered at similar prominence.
    final topBlocks = scored.take(2).map((s) => s.block.text.trim());
    return topBlocks.where((t) => t.isNotEmpty).join(' ').trim();
  }

  void dispose() {
    _recognizer.close();
  }
}

/// NOTE: main.dart currently declares its own top-level
/// `inferenceServiceProvider`. If you move that declaration here instead,
/// delete it from main.dart to avoid two competing providers.
final inferenceServiceProvider = Provider<InferenceService>((ref) {
  final service = InferenceService();
  ref.onDispose(service.dispose);
  return service;
});
