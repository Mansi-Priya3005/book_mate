import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// A single candidate match returned by the Google Books API.
class BookResult {
  final String title;
  final String authors;
  final String? thumbnailUrl;
  final String? description;

  const BookResult({
    required this.title,
    required this.authors,
    this.thumbnailUrl,
    this.description,
  });

  factory BookResult.fromVolumeJson(Map<String, dynamic> json) {
    final info = json['volumeInfo'] as Map<String, dynamic>? ?? {};
    final authorsList = (info['authors'] as List?)?.cast<String>() ?? const [];
    final imageLinks = info['imageLinks'] as Map<String, dynamic>?;

    return BookResult(
      title: info['title'] as String? ?? 'Unknown title',
      authors: authorsList.isEmpty ? 'Unknown author' : authorsList.join(', '),
      // Google Books serves these over http; upgrade to https to avoid
      // cleartext-traffic issues on modern Android.
      thumbnailUrl: (imageLinks?['thumbnail'] as String?)
          ?.replaceFirst('http://', 'https://'),
      description: info['description'] as String?,
    );
  }
}

/// Resolves free-text (typically OCR output from a book cover) into
/// candidate book matches using the public Google Books API.
///
/// No API key is required for basic volume search at this quota level;
/// if you hit rate limits, add `&key=YOUR_KEY` and load it from
/// --dart-define rather than hardcoding it in source.
class BookLookupService {
  static const _baseUrl = 'https://www.googleapis.com/books/v1/volumes';

  final http.Client _client;
  BookLookupService({http.Client? client}) : _client = client ?? http.Client();

  /// Searches for books matching [query]. Returns an empty list on no
  /// match or network failure rather than throwing, since a failed lookup
  /// during a scan should degrade gracefully (e.g. "no match — try again")
  /// rather than crash the scan flow.
  Future<List<BookResult>> search(String query, {int maxResults = 5}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final uri = Uri.parse(_baseUrl).replace(queryParameters: {
      'q': trimmed,
      'maxResults': maxResults.toString(),
    });

    try {
      final response = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return const [];

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final items = body['items'] as List?;
      if (items == null) return const [];

      return items
          .cast<Map<String, dynamic>>()
          .map(BookResult.fromVolumeJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  void dispose() => _client.close();
}

final bookLookupServiceProvider = Provider<BookLookupService>((ref) {
  final service = BookLookupService();
  ref.onDispose(service.dispose);
  return service;
});
