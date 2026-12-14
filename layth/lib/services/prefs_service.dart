import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// تخزين محلي: لغة التطبيق وآخر موضع استماع.
class PrefsService {
  static late SharedPreferences _p;

  /// لغة التطبيق الحالية
  static final ValueNotifier<String> language = ValueNotifier('العربية');

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    language.value = _p.getString('lang') ?? 'العربية';
  }

  // ---------- آخر استماع ----------
  static int get lastTrack => _p.getInt('last_track') ?? 1;
  static int get lastPosMs => _p.getInt('last_pos') ?? 0;

  static Future<void> saveLast(int track, int posMs) async {
    await _p.setInt('last_track', track);
    await _p.setInt('last_pos', posMs);
  }

  // ---------- إعلان المالك ----------
  /// مفتار الإعلان المخفي مؤقتاً (نص + صورة) — لا يُخفى إلا هذا الإعلان.
  static String get adDismissed => _p.getString('ad_dismissed') ?? '';

  static Future<void> setAdDismissed(String value) =>
      _p.setString('ad_dismissed', value);

  // ---------- مسودة إعلان المالك ----------
  static String get adDraftText => _p.getString('ad_draft_t') ?? '';

  static String get adDraftImage => _p.getString('ad_draft_i') ?? '';

  static Future<void> saveAdDraft(String text, String image) async {
    await _p.setString('ad_draft_t', text);
    await _p.setString('ad_draft_i', image);
  }

  // ---------- اللغة ----------
  static Future<void> setLanguage(String value) async {
    language.value = value;
    await _p.setString('lang', value);
  }
}
