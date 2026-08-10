import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'find_on_shelf_screen.dart';

class FindBookQueryScreen extends StatefulWidget {
  const FindBookQueryScreen({super.key});

  @override
  State<FindBookQueryScreen> createState() => _FindBookQueryScreenState();
}

class _FindBookQueryScreenState extends State<FindBookQueryScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _startScanning() {
    final query = _controller.text.trim();
    if (query.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FindOnShelfScreen(query: query),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.travel_explore_outlined, size: 40, color: AppColors.gold),
            const SizedBox(height: 20),
            Text('Find on Shelf', style: theme.textTheme.displayMedium),
            const SizedBox(height: 8),
            Text(
              "Type a title or author, then sweep your camera across "
              "the shelf — we'll tell you the moment it's in view.",
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'e.g. "Hag-Seed" or "Margaret Atwood"',
              ),
              onSubmitted: (_) => _startScanning(),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _startScanning,
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                label: const Text('Start Scanning'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
