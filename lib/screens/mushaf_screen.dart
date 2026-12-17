import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../data/surahs.dart';
import '../services/player_service.dart';
import '../theme/app_theme.dart';
import '../utils.dart';

/// شاشة المصحف — نص السورة بخط القرآني (أميري قرآن) لمتابعة التلاوة.
/// النص مخزَّن داخل التطبيق (يعمل دون إنترنت).
class MushafScreen extends StatefulWidget {
  final int surahNumber;
  const MushafScreen({super.key, required this.surahNumber});

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  static List<dynamic>? _cache; // تحميل مرة واحدة لجميع السور
  bool _loading = true;
  String? _error;

  List<dynamic>? get _surahAyat {
    if (_cache == null) return null;
    return (_cache![widget.surahNumber - 1] as Map)['ayahs'];
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      if (_cache == null) {
        final raw = await rootBundle.loadString('assets/quran_uthmani.json');
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _cache = (data['data'] as Map)['surahs'] as List<dynamic>;
      }
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'تعذّر تحميل نص السورة';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final surah = surahs[widget.surahNumber - 1];
    final player = PlayerService.instance;

    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${surah.name} — المصحف'),
        actions: [
          IconButton(
            tooltip: 'تشغيل التلاوة',
            onPressed: () => player.playSurah(widget.surahNumber),
            icon: const Icon(Icons.play_arrow_rounded,
                color: AppColors.terracotta, size: 30),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.green))
          : _error != null
              ? Center(
                  child: Text(_error!, style: AppText.sub,
                      textAlign: TextAlign.center),
                )
              : _buildText(surah),
    );
  }

  Widget _buildText(Surah surah) {
    final ayat = _surahAyat;
    if (ayat == null || ayat.isEmpty) {
      return Center(child: Text('لا يوجد نص', style: AppText.sub));
    }

    final buffer = StringBuffer();
    // البسملة في بداية كل سورة عدا الفاتحة (آية فيها) والتوبة (لا بسملة فيها)
    if (widget.surahNumber != 1 && widget.surahNumber != 9) {
      buffer.write('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ ');
    }
    for (final a in ayat) {
      final text = a['text'] as String;
      final num = a['number'] as int;
      buffer.write(text.trim());
      buffer.write(' ﴿${toAr(num)}﴾ ');
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 34),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFC9A227), width: 1.4),
          boxShadow: const [AppColors.cardShadow],
        ),
        child: Column(
          children: [
            Text(
              'سورة ${surah.name}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'ArefRuqaa',
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: AppColors.title,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${toAr(surah.ayahs)} آية • ${surah.typeLabel}',
              style: AppText.small,
            ),
            const SizedBox(height: 16),
            const Divider(color: Color(0xFFC9A227), thickness: 1),
            const SizedBox(height: 14),
            SelectableText(
              buffer.toString().trim(),
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontFamily: 'AmiriQuran',
                fontSize: 27,
                height: 2.15,
                color: Color(0xFFEDE3CF),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
