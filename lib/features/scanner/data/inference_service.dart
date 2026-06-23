import 'package:tflite_flutter/tflite_flutter.dart';

class InferenceService {
  Interpreter? _interpreter;

  Future<void> init() async {
    try {
      // Initialize the interpreter with the model file
      _interpreter = await Interpreter.fromAsset('assets/models/mobilenet_v2_1.0_224.tflite');
      print("AI Model loaded successfully!");
      
      // Optional: Print input shape to verify the model loaded correctly
      var inputShape = _interpreter!.getInputTensor(0).shape;
      print("Model input shape: $inputShape");
    } catch (e) {
      print("Failed to load AI model: $e");
    }
  }

  void dispose() {
    _interpreter?.close();
  }
}