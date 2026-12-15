import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../core/errors/app_failure.dart';
import '../../core/utils/bn_format.dart';
import '../location/location_controller.dart';

class WeatherDay {
  const WeatherDay({
    required this.date,
    required this.code,
    required this.high,
    required this.low,
    required this.rainChance,
    required this.gust,
  });

  final DateTime date;

  /// WMO weather code.
  final int code;
  final double high;
  final double low;
  final int rainChance;

  /// Strongest wind gust in km/h.
  final double gust;

  String get emoji => switch (code) {
        0 => '☀️',
        1 || 2 => '🌤️',
        3 => '☁️',
        45 || 48 => '🌫️',
        >= 95 => '⛈️',
        >= 51 => '🌧️',
        _ => '🌤️',
      };

  String get label => switch (code) {
        0 => 'রোদ',
        1 || 2 => 'হালকা মেঘ',
        3 => 'মেঘলা',
        45 || 48 => 'কুয়াশা',
        >= 95 => 'বজ্রসহ বৃষ্টি',
        65 || 82 => 'ভারী বৃষ্টি',
        >= 51 && < 58 => 'গুঁড়ি গুঁড়ি বৃষ্টি',
        >= 51 => 'বৃষ্টি',
        _ => 'আংশিক মেঘলা',
      };

  /// What to watch out for, most serious first. Null on a normal day.
  String? get warning {
    if (code >= 95) return 'বজ্রসহ বৃষ্টি হতে পারে। মাঠে বা খোলা জায়গায় থাকবেন না।';
    if (gust >= 60) return 'ঝোড়ো বাতাস হতে পারে। জিনিসপত্র বেঁধে রাখুন।';
    if (code == 65 || code == 82) {
      return 'ভারী বৃষ্টি হতে পারে। ফসল ও পণ্য ঢেকে রাখুন।';
    }
    if (rainChance >= 60) {
      return 'বৃষ্টির সম্ভাবনা ${Bn.digits(rainChance)}%। পণ্য শুকনো জায়গায় রাখুন।';
    }
    if (high >= 38) return 'খুব গরম পড়বে। বেশি করে পানি খান।';
    if (low <= 10) return 'বেশি শীত পড়বে। শিশু, বয়স্ক ও পশুপাখি গরম রাখুন।';
    if (code == 45 || code == 48) return 'ঘন কুয়াশা হতে পারে। রাস্তায় সাবধানে চলুন।';
    return null;
  }
}

class Weather {
  const Weather({required this.now, required this.days});
  final double now;
  final List<WeatherDay> days;

  factory Weather.fromJson(Map<String, dynamic> j) {
    final d = j['daily'] as Map<String, dynamic>;
    num at(String key, int i) => ((d[key] as List)[i] as num?) ?? 0;
    return Weather(
      now: ((j['current'] as Map)['temperature_2m'] as num).toDouble(),
      days: [
        for (final (i, t) in (d['time'] as List).indexed)
          WeatherDay(
            date: DateTime.parse(t as String),
            code: at('weather_code', i).toInt(),
            high: at('temperature_2m_max', i).toDouble(),
            low: at('temperature_2m_min', i).toDouble(),
            rainChance: at('precipitation_probability_max', i).toInt(),
            gust: at('wind_gusts_10m_max', i).toDouble(),
          ),
      ],
    );
  }

  /// Warning for today or, failing that, tomorrow.
  (String, String)? get alert {
    for (final (i, d) in days.take(2).indexed) {
      if (d.warning case final w?) return (i == 0 ? 'আজ' : 'আগামীকাল', w);
    }
    return null;
  }
}

/// Forecast for the user's area from Open-Meteo. Only a position rounded to
/// about 10 km is sent. Null when no area has been chosen.
final weatherProvider = FutureProvider<Weather?>((ref) async {
  final loc = ref.watch(locationControllerProvider.select((s) => s.location));
  if (loc == null || !loc.hasCoordinates) return null;
  final res = await http
      .get(Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': loc.latitude!.toStringAsFixed(1),
        'longitude': loc.longitude!.toStringAsFixed(1),
        'current': 'temperature_2m',
        'daily':
            'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,wind_gusts_10m_max',
        'timezone': 'Asia/Dhaka',
        'forecast_days': '5',
      }))
      .timeout(const Duration(seconds: 12));
  if (res.statusCode != 200) {
    throw const AppFailure('আবহাওয়ার খবর আনা যায়নি। একটু পরে চেষ্টা করুন।');
  }
  return Weather.fromJson(
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
}, retry: (_, _) => null);
