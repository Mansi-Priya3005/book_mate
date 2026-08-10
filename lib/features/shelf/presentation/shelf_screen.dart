import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../scanner/presentation/find_book_query_screen.dart';
import '../../scanner/presentation/scanner_screen.dart';
import '../data/book.dart';
import '../data/shelf_repository.dart';

class ShelfScreen extends ConsumerWidget {
  const ShelfScreen({super.key});

  Future<void> _openScanner(BuildContext context, WidgetRef ref) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ScannerScreen()),
    );
    // Covers the case where a book was added while this screen was
    // backgrounded — cheap no-op if nothing changed.
    ref.invalidate(shelfProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shelfAsync = ref.watch(shelfProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Shelf'),
        actions: [
          IconButton(
            icon: const Icon(Icons.travel_explore_outlined),
            tooltip: 'Find on Shelf',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FindBookQueryScreen()),
            ),
          ),
        ],
      ),
      body: shelfAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Could not load your shelf.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
        data: (books) => books.isEmpty
            ? _EmptyShelf(onScan: () => _openScanner(context, ref))
            : _ShelfList(books: books),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openScanner(context, ref),
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.textOnNavy,
        elevation: 2,
        child: const Icon(Icons.camera_alt_outlined),
      ),
    );
  }
}

class _EmptyShelf extends StatelessWidget {
  final VoidCallback onScan;
  const _EmptyShelf({required this.onScan});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_stories_outlined,
              size: 56,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 20),
            Text('Your shelf is empty', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Scan a book cover to add it here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: onScan,
              icon: const Icon(Icons.camera_alt_outlined, size: 18),
              label: const Text('Scan a book'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShelfList extends StatelessWidget {
  final List<Book> books;
  const _ShelfList({required this.books});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      itemCount: books.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) => _ShelfBookCard(book: books[i]),
    );
  }
}

class _ShelfBookCard extends StatelessWidget {
  final Book book;
  const _ShelfBookCard({required this.book});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppTheme.softShadow,
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 56,
              height: 80,
              color: AppColors.surfaceMuted,
              child: book.thumbnailUrl != null
                  ? Image.network(book.thumbnailUrl!, fit: BoxFit.cover)
                  : Icon(Icons.menu_book_rounded, color: AppColors.gold, size: 26),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  style: theme.textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  book.authors,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  'Added ${_relativeDate(book.scannedAt)}',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _relativeDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.month}/${date.day}/${date.year}';
  }
}
