import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() {
  Intl.defaultLocale = 'ru_RU';
  runApp(const NewsApp());
}

class NewsApp extends StatelessWidget {
  const NewsApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Новостной клиент',
      theme: ThemeData(
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.deepPurple,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        // Глобальный стиль для ElevatedButton
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFECE5F3),
            foregroundColor: const Color(0xFF6750A4),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
        ),
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ru', 'RU'),
        Locale('en', 'US'),
      ],
      home: const NewsHomePage(),
    );
  }
}


// Модель новости
class News {
  final int id;
  final String title;
  final String summary;
  final String imageUrl;
  final String newssite;
  final String publishedAt;
  final List<dynamic> launches;
  final String url;

  News({
    required this.id,
    required this.title,
    required this.summary,
    required this.imageUrl,
    required this.newssite,
    required this.publishedAt,
    required this.launches,
    required this.url,
  });

  factory News.fromJson(Map<String, dynamic> json) {
    return News(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      summary: json['summary'] ?? '',
      imageUrl: json['image_url'] ?? '',
      newssite: json['news_site'] ?? 'Unknown',
      publishedAt: json['published_at'] ?? '',
      launches: json['launches'] is List ? json['launches'] : [],
      url: json['url'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'summary': summary,
      'image_url': imageUrl,
      'news_site': newssite,
      'published_at': publishedAt,
      'launches': launches,
      'url': url,
    };
  }
}

// Сервис для загрузки новостей
class NewsService {
  static const String baseUrl = 'https://api.spaceflightnewsapi.net/v4/articles';

  static Future<List<News>> fetchNews({int limit = 50}) async {
    try {
      final url = Uri.parse('$baseUrl?limit=$limit&ordering=-published_at');
      
      final response = await http.get(url).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final List<dynamic> articles = json['results'] ?? [];
        
        List<News> newsList = [];
        for (var article in articles) {
          try {
            newsList.add(News.fromJson(article as Map<String, dynamic>));
          } catch (e) {
            print('Ошибка парсинга новости: $e');
            // Пропускаем проблемные новости
            continue;
          }
        }
        
        return newsList;
      } else {
        throw Exception('Ошибка загрузки новостей: ${response.statusCode}');
      }
    } catch (e) {
      print('Ошибка: $e');
      throw Exception('Ошибка подключения: $e');
    }
  }
}


class NewsHomePage extends StatefulWidget {
  const NewsHomePage({Key? key}) : super(key: key);

  @override
  State<NewsHomePage> createState() => _NewsHomePageState();
}

class _NewsHomePageState extends State<NewsHomePage> {
  late SharedPreferences _prefs;
  List<News> _allNews = [];
  List<News> _filteredNews = [];
  List<News> _recentNews = [];
  
  String _sortOrder = 'desc'; // 'asc' или 'desc'
  String _selectedSite = 'Все';
  DateTime? _selectedDate;
  int _currentTab = 0;

  Set<String> _newsites = {};

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    _prefs = await SharedPreferences.getInstance();
    await _loadRecentNews();
    await _loadNews();
  }

  Future<void> _loadNews() async {
    try {
      final news = await NewsService.fetchNews();
      setState(() {
        _allNews = news;
        _newsites = _allNews.map((n) => n.newssite).toSet();
        _applyFilters();
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка загрузки: $e')),
      );
    }
  }

  Future<void> _loadRecentNews() async {
    final String? recentJson = _prefs.getString('recentNews');
    if (recentJson != null) {
      final List<dynamic> decoded = jsonDecode(recentJson);
      setState(() {
        _recentNews = decoded.map((n) => News.fromJson(n)).toList();
      });
    }
  }

  Future<void> _saveRecentNews(News news) async {
    // Удаляем дубликат если существует
    _recentNews.removeWhere((n) => n.id == news.id);
    // Добавляем в начало
    _recentNews.insert(0, news);
    // Сохраняем только последние 10
    if (_recentNews.length > 10) {
      _recentNews = _recentNews.sublist(0, 10);
    }
    
    await _prefs.setString(
      'recentNews',
      jsonEncode(_recentNews.map((n) => n.toJson()).toList()),
    );
  }

  void _applyFilters() {
    List<News> filtered = List.from(_allNews);

    // Фильтр по источнику
    if (_selectedSite != 'Все') {
      filtered =
          filtered.where((news) => news.newssite == _selectedSite).toList();
    }

    // Фильтр по дате
    if (_selectedDate != null) {
      filtered = filtered.where((news) {
        final newsDate = DateTime.parse(news.publishedAt);
        return newsDate.year == _selectedDate!.year &&
            newsDate.month == _selectedDate!.month &&
            newsDate.day == _selectedDate!.day;
      }).toList();
    }

    // Сортировка
    filtered.sort((a, b) {
      final dateA = DateTime.parse(a.publishedAt);
      final dateB = DateTime.parse(b.publishedAt);
      if (_sortOrder == 'asc') {
        return dateA.compareTo(dateB);
      } else {
        return dateB.compareTo(dateA);
      }
    });

    setState(() {
      _filteredNews = filtered;
    });
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd.MM.yyyy HH:mm', 'ru_RU').format(date);
    } catch (e) {
      return dateString;
    }
  }

  String _getRelativeTime(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays > 0) {
        return '${difference.inDays} дн. назад';
      } else if (difference.inHours > 0) {
        return '${difference.inHours} ч. назад';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes} мин. назад';
      } else {
        return 'Только что';
      }
    } catch (e) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Новостной клиент')),
      body: _currentTab == 0 ? _buildNewsTab() : _buildRecentTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentTab,
        onTap: (index) => setState(() => _currentTab = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.newspaper),
            label: 'Новости',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'История',
          ),
        ],
      ),
    );
  }

  Widget _buildNewsTab() {
    return Column(
      children: [
        // Фильтры и сортировка
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Выбор источника
              const Text('Источник новостей:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        setState(() => _selectedSite = 'Все');
                        _applyFilters();
                      },
                      child: const Text('Все'),
                    ),
                    const SizedBox(width: 8),
                    ..._newsites.toList().map((site) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ElevatedButton(
                          onPressed: () {
                            setState(() => _selectedSite = site);
                            _applyFilters();
                          },
                          child: Text(site, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Выбор даты
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                          _applyFilters();
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today),
                            const SizedBox(width: 8),
                            Text(_selectedDate != null
                                ? DateFormat('dd.MM.yyyy')
                                    .format(_selectedDate!)
                                : 'Выбрать дату'),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_selectedDate != null)
                    IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        setState(() => _selectedDate = null);
                        _applyFilters();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Сортировка
              Row(
                children: [
                  const Text('Сортировка:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() =>
                          _sortOrder = _sortOrder == 'asc' ? 'desc' : 'asc');
                      _applyFilters();
                    },
                    icon: Icon(_sortOrder == 'asc'
                        ? Icons.arrow_upward
                        : Icons.arrow_downward),
                    label: Text(_sortOrder == 'asc' ? 'Сначала старые' : 'Сначала новые'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // Список новостей
        Expanded(
          child: _filteredNews.isEmpty
              ? const Center(child: Text('Новости не найдены'))
              : ListView.builder(
                  itemCount: _filteredNews.length,
                  itemBuilder: (context, index) {
                    final news = _filteredNews[index];
                    return NewsCard(
                      news: news,
                      onTap: () {
                        _saveRecentNews(news);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                NewsDetailPage(news: news),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRecentTab() {
    return _recentNews.isEmpty
        ? const Center(
            child: Text('История просмотров пуста'),
          )
        : ListView.builder(
            itemCount: _recentNews.length,
            itemBuilder: (context, index) {
              final news = _recentNews[index];
              return NewsCard(
                news: news,
                onTap: () {
                  _saveRecentNews(news);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NewsDetailPage(news: news),
                    ),
                  );
                },
              );
            },
          );
  }
}

class NewsCard extends StatelessWidget {
  final News news;
  final VoidCallback onTap;

  const NewsCard({
    required this.news,
    required this.onTap,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Изображение
            if (news.imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  news.imageUrl,
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 100,
                      height: 100,
                      color: Colors.grey.shade300,
                      child: const Icon(Icons.image_not_supported),
                    );
                  },
                ),
              ),
            const SizedBox(width: 12),
            // Информация
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      news.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      news.summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            news.newssite,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          _getRelativeTime(news.publishedAt),
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getRelativeTime(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays > 0) {
        return '${difference.inDays} дн. назад';
      } else if (difference.inHours > 0) {
        return '${difference.inHours} ч. назад';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes} мин. назад';
      } else {
        return 'Только что';
      }
    } catch (e) {
      return '';
    }
  }
}

class NewsDetailPage extends StatelessWidget {
  final News news;

  const NewsDetailPage({required this.news, Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Новость'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Изображение
            if (news.imageUrl.isNotEmpty)
              Image.network(
                news.imageUrl,
                width: double.infinity,
                height: 250,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: double.infinity,
                    height: 250,
                    color: Colors.grey.shade300,
                    child: const Icon(Icons.image_not_supported, size: 50),
                  );
                },
              ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Заголовок
                  Text(
                    news.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Метаинформация
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.deepPurple.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          news.newssite,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Text(
                        _formatDate(news.publishedAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Краткое описание
                  const Text(
                    'Описание',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    news.summary,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Источник
                  const Text(
                    'Полная новость',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Ссылка на источник скопирована'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.open_in_browser),
                    label: const Text('Открыть на сайте'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd.MM.yyyy HH:mm', 'ru_RU').format(date);
    } catch (e) {
      return dateString;
    }
  }
}
