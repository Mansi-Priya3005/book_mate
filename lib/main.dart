import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'features/shelf/presentation/shelf_screen.dart';

void main() {
  // Always call this when using plugins before runApp
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BookMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const ShelfScreen(),
    );
  }
}
