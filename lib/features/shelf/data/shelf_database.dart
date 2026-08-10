import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'book.dart';

/// Thin wrapper around a single sqflite [Database] holding the `books`
/// table. Kept separate from the Riverpod provider (see
/// shelf_repository.dart) so the persistence logic itself has no
/// framework dependency and can be tested or swapped independently.
class ShelfDatabase {
  static const _dbName = 'book_mate.db';
  static const _dbVersion = 1;
  static const table = 'books';

  Database? _db;

  Future<void> init() async {
    if (_db != null) return;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            authors TEXT NOT NULL,
            thumbnailUrl TEXT,
            description TEXT,
            scannedAt INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  Database get _requireDb {
    final db = _db;
    if (db == null) {
      throw StateError('ShelfDatabase.init() must be called before use.');
    }
    return db;
  }

  /// Inserts [book] and returns it with the id sqflite assigned.
  Future<Book> insertBook(Book book) async {
    final id = await _requireDb.insert(
      table,
      book.toMap()..remove('id'), // let sqlite assign the id
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return book.copyWith(id: id);
  }

  /// Most recently scanned first.
  Future<List<Book>> getAllBooks() async {
    final rows = await _requireDb.query(table, orderBy: 'scannedAt DESC');
    return rows.map(Book.fromMap).toList();
  }

  Future<void> deleteBook(int id) async {
    await _requireDb.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
