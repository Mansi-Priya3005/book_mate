import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'book.dart';
import 'shelf_database.dart';

/// Opens (once) and provides the shelf's SQLite database.
final shelfDatabaseProvider = FutureProvider<ShelfDatabase>((ref) async {
  final db = ShelfDatabase();
  await db.init();
  ref.onDispose(db.close);
  return db;
});

/// The current contents of the shelf, most recent scan first.
///
/// After inserting a new book, call `ref.invalidate(shelfProvider)` to
/// refetch — simpler than a StreamProvider for a shelf that only changes
/// on explicit user action (add/delete), not continuously.
final shelfProvider = FutureProvider<List<Book>>((ref) async {
  final db = await ref.watch(shelfDatabaseProvider.future);
  return db.getAllBooks();
});
