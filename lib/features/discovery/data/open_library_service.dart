import 'dart:convert';

import 'package:http/http.dart' as http;
import 'book_repository.dart';

/// Finds books that are not in the BookHive catalogue yet.
class OpenLibraryService {
  static const _languages = {
    'eng': 'English',
    'fre': 'French',
    'ara': 'Arabic',
  };
  static const _genres = {
    'romance': 'Romance',
    'fantasy': 'Fantasy',
    'mystery': 'Mystery',
    'detective': 'Mystery',
    'historical': 'Historical',
    'satire': 'Satire',
    'biography': 'Nonfiction',
    'history': 'Nonfiction',
    'fiction': 'Fiction',
  };

  final http.Client _client;

  OpenLibraryService([http.Client? client]) : _client = client ?? http.Client();

  Future<List<NewBook>> search(String query) async {
    final text = query.trim();
    if (text.length < 3) return const [];
    final response = await _client.get(
      Uri.https('openlibrary.org', '/search.json', {
        'q': text,
        'limit': '20',
        'fields': 'title,author_name,first_publish_year,'
            'number_of_pages_median,cover_i,isbn,language,subject',
      }),
      headers: {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw http.ClientException(
          'Open Library answered ${response.statusCode}');
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map;
    return parse(body['docs'] as List<dynamic>? ?? const []);
  }

  static List<NewBook> parse(List<dynamic> docs) {
    final books = <NewBook>[];
    for (final doc in docs.whereType<Map<String, dynamic>>()) {
      final title = doc['title'] as String?;
      final authors = _strings(doc['author_name']);
      if (title == null || authors.isEmpty) continue;
      final isbns = _strings(doc['isbn']);
      final cover = doc['cover_i'] as num?;
      books.add(
        NewBook(
          title: title,
          author: authors.first,
          year: (doc['first_publish_year'] as num?)?.toInt(),
          pages: (doc['number_of_pages_median'] as num?)?.toInt(),
          isbn: isbns.firstWhere(
            (isbn) => isbn.length == 13,
            orElse: () => isbns.isEmpty ? '' : isbns.first,
          ),
          language: _firstMatch(_strings(doc['language']), _languages),
          genre: _genreOf(_strings(doc['subject'])),
          coverUrl: cover == null
              ? null
              : 'https://covers.openlibrary.org/b/id/${cover.toInt()}-M.jpg',
        ),
      );
    }
    return books;
  }

  static List<String> _strings(Object? value) =>
      (value as List<dynamic>? ?? const []).map((e) => e.toString()).toList();

  // A book translated into many languages lists them all; English, French and
  // Arabic are the ones the filters offer.
  static String _firstMatch(List<String> codes, Map<String, String> names) {
    for (final entry in names.entries) {
      if (codes.contains(entry.key)) return entry.value;
    }
    return '';
  }

  static String _genreOf(List<String> subjects) {
    final text = subjects.join(' ').toLowerCase();
    for (final entry in _genres.entries) {
      if (text.contains(entry.key)) return entry.value;
    }
    return '';
  }
}
