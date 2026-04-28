import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'article.dart';

class NewsApiService {
  final String apiKey = '6e81f0d0a7ff4fdf85729cf0ccf8841d';
  final String baseUrl = 'https://newsapi.org/v2/';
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
      String url;
      if (query != null && query.isNotEmpty) {
        url = '${baseUrl}everything?q=$query&pageSize=$pageSize&page=$page&apiKey=$apiKey';
      } else {
        url = '${baseUrl}top-headlines?country=$country&pageSize=$pageSize&page=$page&apiKey=$apiKey';
      }

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        final List<dynamic> articlesJson = jsonData['articles'];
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