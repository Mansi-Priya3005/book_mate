import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Provider to manage the CameraController
final cameraControllerProvider = FutureProvider<CameraController>((ref) async {
  final cameras = await availableCameras();
  final controller = CameraController(cameras[0], ResolutionPreset.high);
  await controller.initialize();
  
  ref.onDispose(() => controller.dispose());
  return controller;
});