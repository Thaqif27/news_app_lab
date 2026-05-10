import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'article.dart';

class NewsApiService {
  final String baseUrl = 'http://192.168.0.107:3000';
  static const String _cacheKey = 'cached_articles';
  static const String _cacheTimeKey = 'cache_time';
  static const int _cacheDurationMinutes = 30;

  Future<List<Article>> fetchTopHeadlines({
    String country = 'us',
    int page = 1,
    int pageSize = 20,
    String? query,
  }) async {
    try {
      // ✅ One single URL for everything
      final String url = '$baseUrl/news';

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        // ✅ Node.js returns a plain list [], not { "articles": [] }
        final List<dynamic> articlesJson = json.decode(response.body);
        final articles = articlesJson
            .map((jsonItem) => Article.fromJson(jsonItem))
            .toList();

        // Cache only the first page of non-search results
        if (page == 1 && query == null) {
          await _cacheArticles(articles);
        }

        return articles;
      } else {
        throw Exception('Failed to load news');
      }
    } catch (e) {
      // On network error, try returning cached articles
      if (page == 1 && query == null) {
        final cached = await getCachedArticles();
        if (cached.isNotEmpty) return cached;
      }
      rethrow;
    }
  }

  Future<void> _cacheArticles(List<Article> articles) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = articles.map((a) => json.encode(a.toJson())).toList();
    await prefs.setStringList(_cacheKey, jsonList);
    await prefs.setInt(_cacheTimeKey, DateTime.now().millisecondsSinceEpoch);
  }

  Future<List<Article>> getCachedArticles() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = prefs.getStringList(_cacheKey);
    if (jsonList == null) return [];
    return jsonList
        .map((s) => Article.fromJson(json.decode(s)))
        .toList();
  }

  Future<bool> isCacheValid() async {
    final prefs = await SharedPreferences.getInstance();
    final cacheTime = prefs.getInt(_cacheTimeKey);
    if (cacheTime == null) return false;
    final diff = DateTime.now().millisecondsSinceEpoch - cacheTime;
    return diff < _cacheDurationMinutes * 60 * 1000;
  }
}