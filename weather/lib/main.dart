import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() {
  // Инициализируем локализацию для русского языка
  Intl.defaultLocale = 'ru_RU';
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Прогноз погоды',
      theme: ThemeData(
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.blue,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      // Добавляем локализацию
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ru', 'RU'),
        Locale('en', 'US'),
      ],
      home: const WeatherHomePage(),
    );
  }
}

// Модель текущей погоды
class CurrentWeather {
  final String city;
  final double temperature;
  final double feelsLike;
  final int humidity;
  final int pressure;
  final double windSpeed;
  final String weatherCode;
  final String description;

  CurrentWeather({
    required this.city,
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.pressure,
    required this.windSpeed,
    required this.weatherCode,
    required this.description,
  });
}

// Модель прогноза на день
class DailyForecast {
  final String date;
  final double tempMax;
  final double tempMin;
  final String weatherCode;
  final String description;
  final int precipitation;
  final double windSpeed;

  DailyForecast({
    required this.date,
    required this.tempMax,
    required this.tempMin,
    required this.weatherCode,
    required this.description,
    required this.precipitation,
    required this.windSpeed,
  });
}

// Координаты городов
const Map<String, Map<String, double>> cities = {
  'Ханты-Мансийск': {'latitude': 61.0025, 'longitude': 69.0189},
  'Москва': {'latitude': 55.7558, 'longitude': 37.6176},
  'Санкт-Петербург': {'latitude': 59.9343, 'longitude': 30.3351},
  'Екатеринбург': {'latitude': 56.8389, 'longitude': 60.6057},
  'Майами': {'latitude': 25.7617, 'longitude': -80.1918},
};

class WeatherService {
  static const String baseUrl = 'https://api.open-meteo.com/v1';

  static String _getWeatherDescription(int code) {
    switch (code) {
      case 0:
        return 'Ясно';
      case 1:
      case 2:
        return 'Облачно';
      case 3:
        return 'Переменная облачность';
      case 45:
      case 48:
        return 'Туман';
      case 51:
      case 53:
      case 55:
        return 'Морось';
      case 61:
      case 63:
      case 65:
        return 'Дождь';
      case 71:
      case 73:
      case 75:
        return 'Снег';
      case 77:
        return 'Снежные зёрна';
      case 80:
      case 81:
      case 82:
        return 'Ливень';
      case 85:
      case 86:
        return 'Снежный ливень';
      case 95:
      case 96:
      case 99:
        return 'Гроза';
      default:
        return 'Неизвестно';
    }
  }

  static IconData _getWeatherIcon(int code) {
    switch (code) {
      case 0:
        return Icons.wb_sunny;
      case 1:
      case 2:
        return Icons.cloud;
      case 3:
        return Icons.cloud_queue;
      case 45:
      case 48:
        return Icons.cloud_queue;
      case 51:
      case 53:
      case 55:
      case 61:
      case 63:
      case 65:
        return Icons.grain;
      case 71:
      case 73:
      case 75:
        return Icons.ac_unit;
      case 77:
        return Icons.ac_unit;
      case 80:
      case 81:
      case 82:
        return Icons.cloud_download;
      case 85:
      case 86:
        return Icons.cloud_download;
      case 95:
      case 96:
      case 99:
        return Icons.flash_on;
      default:
        return Icons.cloud;
    }
  }

  static Future<CurrentWeather> fetchCurrentWeather(
      String city, double latitude, double longitude) async {
    try {
      final url = Uri.parse(
        '$baseUrl/forecast?latitude=$latitude&longitude=$longitude&current=temperature_2m,relative_humidity_2m,apparent_temperature,pressure_msl,weather_code,wind_speed_10m&timezone=auto',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final current = json['current'];

        return CurrentWeather(
          city: city,
          temperature: (current['temperature_2m'] as num).toDouble(),
          feelsLike: (current['apparent_temperature'] as num).toDouble(),
          humidity: (current['relative_humidity_2m'] as num).toInt(),
          pressure: (current['pressure_msl'] as num).toInt(),
          windSpeed: (current['wind_speed_10m'] as num).toDouble(),
          weatherCode: current['weather_code'].toString(),
          description: _getWeatherDescription(current['weather_code'] as int),
        );
      } else {
        throw Exception('Ошибка загрузки данных');
      }
    } catch (e) {
      throw Exception('Ошибка подключения: $e');
    }
  }

  static Future<List<DailyForecast>> fetchForecast(
      double latitude, double longitude) async {
    try {
      final url = Uri.parse(
        '$baseUrl/forecast?latitude=$latitude&longitude=$longitude&daily=temperature_2m_max,temperature_2m_min,weather_code,precipitation_sum,wind_speed_10m_max&timezone=auto&forecast_days=7',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final daily = json['daily'];

        List<DailyForecast> forecasts = [];
        for (int i = 0; i < (daily['time'] as List).length; i++) {
          forecasts.add(DailyForecast(
            date: daily['time'][i],
            tempMax: (daily['temperature_2m_max'][i] as num).toDouble(),
            tempMin: (daily['temperature_2m_min'][i] as num).toDouble(),
            weatherCode: daily['weather_code'][i].toString(),
            description:
                _getWeatherDescription(daily['weather_code'][i] as int),
            precipitation: (daily['precipitation_sum'][i] as num).toInt(),
            windSpeed:
                (daily['wind_speed_10m_max'][i] as num).toDouble(),
          ));
        }
        return forecasts;
      } else {
        throw Exception('Ошибка загрузки прогноза');
      }
    } catch (e) {
      throw Exception('Ошибка подключения: $e');
    }
  }

  static IconData getWeatherIcon(int code) => _getWeatherIcon(code);
}

class WeatherHomePage extends StatefulWidget {
  const WeatherHomePage({Key? key}) : super(key: key);

  @override
  State<WeatherHomePage> createState() => _WeatherHomePageState();
}

class _WeatherHomePageState extends State<WeatherHomePage> {
  String _selectedCity = 'Ханты-Мансийск';
  late Future<CurrentWeather> _currentWeatherFuture;
  late Future<List<DailyForecast>> _forecastFuture;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  void _loadWeather() {
    final coords = cities[_selectedCity]!;
    setState(() {
      _currentWeatherFuture = WeatherService.fetchCurrentWeather(
        _selectedCity,
        coords['latitude']!,
        coords['longitude']!,
      );
      _forecastFuture = WeatherService.fetchForecast(
        coords['latitude']!,
        coords['longitude']!,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Прогноз погоды')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Выбор города
              DropdownButton<String>(
                value: _selectedCity,
                isExpanded: true,
                items: cities.keys
                    .map((city) =>
                        DropdownMenuItem(value: city, child: Text(city)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedCity = value);
                    _loadWeather();
                  }
                },
              ),
              const SizedBox(height: 16),

              // Текущая погода
              FutureBuilder<CurrentWeather>(
                future: _currentWeatherFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Ошибка: ${snapshot.error}',
                        style: const TextStyle(color: Colors.red),
                      ),
                    );
                  }

                  final weather = snapshot.data!;
                  final weatherCode = int.parse(weather.weatherCode);
                  final icon =
                      WeatherService.getWeatherIcon(weatherCode);

                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blue.shade300, Colors.blue.shade600],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          weather.city,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(icon,
                                size: 80, color: Colors.white),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${weather.temperature.toStringAsFixed(1)}°C',
                                    style: const TextStyle(
                                      fontSize: 48,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    weather.description,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      color: Colors.white70,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Ощущается как ${weather.feelsLike.toStringAsFixed(1)}°C',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _WeatherInfo(
                              icon: Icons.opacity,
                              label: 'Влажность',
                              value: '${weather.humidity}%',
                            ),
                            _WeatherInfo(
                              icon: Icons.speed,
                              label: 'Ветер',
                              value: '${weather.windSpeed.toStringAsFixed(1)} м/с',
                            ),
                            _WeatherInfo(
                              icon: Icons.compress,
                              label: 'Давление',
                              value: '${weather.pressure} гПа',
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),

              // Прогноз на 7 дней
              const Text(
                'Прогноз на неделю',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              FutureBuilder<List<DailyForecast>>(
                future: _forecastFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Text(
                      'Ошибка: ${snapshot.error}',
                      style: const TextStyle(color: Colors.red),
                    );
                  }

                  final forecasts = snapshot.data ?? [];
                  return Column(
                    children: forecasts.map((forecast) {
                      final weatherCode =
                          int.parse(forecast.weatherCode);
                      final icon =
                          WeatherService.getWeatherIcon(weatherCode);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Icon(icon, size: 40, color: Colors.blue),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      DateFormat('EEEE, dd MMMM', 'ru_RU')
                                          .format(
                                              DateTime.parse(forecast.date)),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      forecast.description,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${forecast.tempMax.toStringAsFixed(0)}° / ${forecast.tempMin.toStringAsFixed(0)}°',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '💧 ${forecast.precipitation}%',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  Text(
                                    '💨 ${forecast.windSpeed.toStringAsFixed(1)} м/с',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeatherInfo extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _WeatherInfo({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 24, color: Colors.white),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
