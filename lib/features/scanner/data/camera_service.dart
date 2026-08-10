import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider to manage the CameraController.
///
/// Exposed as a FutureProvider so consumers get loading/error states for
/// free via AsyncValue — no cameras, permission denial, and init failures
/// all surface here rather than throwing uncaught inside a widget.
final cameraControllerProvider = FutureProvider<CameraController>((ref) async {
  final cameras = await availableCameras();

  if (cameras.isEmpty) {
    throw CameraException('noCamerasAvailable', 'No cameras found on this device.');
  }

  // Don't assume index 0 is the back camera — pick it explicitly, and
  // fall back to whatever's available (e.g. front-only devices/emulators).
  final backCamera = cameras.firstWhere(
    (c) => c.lensDirection == CameraLensDirection.back,
    orElse: () => cameras.first,
  );

  final controller = CameraController(
    backCamera,
    ResolutionPreset.high,
    // Needed for live-stream OCR (Find on Shelf) — ML Kit expects NV21 on
    // Android and BGRA8888 on iOS. This only affects startImageStream();
    // takePicture() (used by the single-shot add-to-shelf flow) always
    // produces a JPEG regardless of this setting.
    imageFormatGroup: defaultTargetPlatform == TargetPlatform.android
        ? ImageFormatGroup.nv21
        : ImageFormatGroup.bgra8888,
  );
  await controller.initialize();

  ref.onDispose(() => controller.dispose());
  return controller;
});
