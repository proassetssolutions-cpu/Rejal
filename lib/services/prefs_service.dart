import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// تخزين محلي: المفضلة، آخر موضع استماع، ولغة التطبيق.
class PrefsService {
  static late SharedPreferences _p;

  /// لغة التطبيق الحالية (تُعرض في زر اللغة بالشاشة الرئيسية)
  static final ValueNotifier<String> language = ValueNotifier('العربية');

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    language.value = _p.getString('lang') ?? 'العربية';
  }

  // ---------- المفضلة ----------
  static List<int> get favorites =>
      (_p.getStringList('favorites') ?? const [])
          .map(int.parse)
          .toList()
        ..sort();

  static bool isFavorite(int number) =>
      (_p.getStringList('favorites') ?? const []).contains('$number');

  static Future<void> toggleFavorite(int number) async {
    final list = _p.getStringList('favorites') ?? <String>[];
    final key = '$number';
    if (list.contains(key)) {
      list.remove(key);
    } else {
      list.add(key);
    }
    await _p.setStringList('favorites', list);
    favoritesVersion.value++;
  }

  /// يُبلَّغ عند تغيّر قائمة المفضلة (لإعادة بناء الواجهة تلقائيًا)
  static final ValueNotifier<int> favoritesVersion = ValueNotifier(0);

  // ---------- آخر استماع ----------
  static int get lastSurah => _p.getInt('last_surah') ?? 108;
  static int get lastPosMs => _p.getInt('last_pos') ?? 40000;

  static Future<void> saveLast(int surah, int posMs) async {
    await _p.setInt('last_surah', surah);
    await _p.setInt('last_pos', posMs);
  }

  // ---------- أدعية تضيفها من الجهاز ----------
  static List<Map<String, String>> get customDuas {
    final raw = _p.getStringList('custom_duas') ?? const <String>[];
    return raw.map((e) {
      final i = e.indexOf('|');
      if (i < 0) return {'t': e, 'x': ''};
      return {
        't': e.substring(0, i),
        'x': e.substring(i + 1),
      };
    }).toList();
  }

  static Future<void> addCustomDua(String title, String text) async {
    final list = _p.getStringList('custom_duas') ?? <String>[];
    list.add('$title|$text');
    await _p.setStringList('custom_duas', list);
  }

  static Future<void> removeCustomDua(int index) async {
    final list = _p.getStringList('custom_duas') ?? <String>[];
    if (index >= 0 && index < list.length) {
      list.removeAt(index);
      await _p.setStringList('custom_duas', list);
    }
  }

  // ---------- اللغة ----------
  static Future<void> setLanguage(String value) async {
    language.value = value;
    await _p.setString('lang', value);
  }
}
