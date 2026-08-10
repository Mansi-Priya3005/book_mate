import '../../scanner/data/book_lookup_service.dart';

/// A book saved to the user's local shelf.
class Book {
  final int? id; // null until inserted; sqflite assigns it on insert
  final String title;
  final String authors;
  final String? thumbnailUrl;
  final String? description;
  final DateTime scannedAt;

  const Book({
    this.id,
    required this.title,
    required this.authors,
    this.thumbnailUrl,
    this.description,
    required this.scannedAt,
  });

  /// Builds a shelf entry from a scan result, stamped with the current time.
  factory Book.fromResult(BookResult result) {
    return Book(
      title: result.title,
      authors: result.authors,
      thumbnailUrl: result.thumbnailUrl,
      description: result.description,
      scannedAt: DateTime.now(),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'authors': authors,
      'thumbnailUrl': thumbnailUrl,
      'description': description,
      // Stored as epoch millis — sortable, timezone-unambiguous, and
      // avoids relying on sqflite's (nonexistent) native DATETIME type.
      'scannedAt': scannedAt.millisecondsSinceEpoch,
    };
  }

  factory Book.fromMap(Map<String, Object?> map) {
    return Book(
      id: map['id'] as int?,
      title: map['title'] as String,
      authors: map['authors'] as String,
      thumbnailUrl: map['thumbnailUrl'] as String?,
      description: map['description'] as String?,
      scannedAt: DateTime.fromMillisecondsSinceEpoch(map['scannedAt'] as int),
    );
  }

  Book copyWith({int? id}) {
    return Book(
      id: id ?? this.id,
      title: title,
      authors: authors,
      thumbnailUrl: thumbnailUrl,
      description: description,
      scannedAt: scannedAt,
    );
  }
}
