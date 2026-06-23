import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'features/scanner/presentation/scanner_screen.dart';
import 'features/scanner/data/inference_service.dart'; // Import your service

// Define the provider
final inferenceServiceProvider = Provider<InferenceService>((ref) => InferenceService());

void main() {
  // Required to ensure plugins (like camera or tflite) are initialized
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget { // Change to ConsumerWidget to use ref
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Trigger model loading once on startup
    ref.read(inferenceServiceProvider).init();

    return MaterialApp(
      title: 'BookMate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ScannerScreen(),
    );
  }
}