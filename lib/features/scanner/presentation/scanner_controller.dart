import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/camera_service.dart';

// State class to track detection
class ScannerState {
  final bool isDetecting;
  final String? detectedBook;
  ScannerState({this.isDetecting = false, this.detectedBook});
}

class ScannerController extends StateNotifier<ScannerState> {
  ScannerController() : super(ScannerState());

  void startDetection() {
    state = ScannerState(isDetecting: true);
    // Logic for calling the isolated ML model will go here
  }
}

final scannerProvider = StateNotifierProvider<ScannerController, ScannerState>((ref) {
  return ScannerController();
});
