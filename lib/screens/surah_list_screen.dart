import 'package:flutter/material.dart';

import '../data/surahs.dart';
import '../services/download_service.dart';
import '../services/player_service.dart';
import '../services/prefs_service.dart';
import '../theme/app_theme.dart';
import '../utils.dart';
import 'mushaf_screen.dart';
import 'player_screen.dart';

/// فهرس السور الـ١١٤ مع بحث وتشغيل وتحميل ومفضلة
class SurahListScreen extends StatefulWidget {
  const SurahListScreen({super.key});

  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  String _query = '';
  RecitationStyle _style = RecitationStyle.murattal;

  List<Surah> get _filtered {
    final q = _query.trim();
    if (q.isEmpty) return surahs;
    return surahs.where((s) {
      return s.name.contains(q) ||
          toAr(s.number).contains(q) ||
          s.number.toString() == q;
    }).toList();
  }

  void _play(Surah surah) {
    PlayerService.instance.playSurah(surah.number, style: _style);
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PlayerScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('فهرس السور'),
        actions: [
          PopupMenuButton<RecitationStyle>(
            icon: const Icon(Icons.tune),
            tooltip: 'جودة الصوت',
            color: AppColors.cardSoft,
            onSelected: (style) => setState(() => _style = style),
            itemBuilder: (_) => RecitationStyle.values
                .map(
                  (style) => PopupMenuItem(
                    value: style,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (style == _style)
                          const Icon(Icons.check,
                              size: 18, color: AppColors.green)
                        else
                          const SizedBox(width: 18),
                        const SizedBox(width: 8),
                        Text(style.label),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              textAlign: TextAlign.right,
              decoration: InputDecoration(
                hintText: 'ابحث عن سورة...',
                hintStyle: AppText.sub,
                prefixIcon:
                    const Icon(Icons.search, color: AppColors.subtitle),
                filled: true,
                fillColor: AppColors.cardSoft,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              itemCount: _filtered.length,
              itemBuilder: (context, index) =>
                  _SurahTile(surah: _filtered[index], onPlay: _play),
            ),
          ),
        ],
      ),
    );
  }
}

class _SurahTile extends StatelessWidget {
  final Surah surah;
  final ValueChanged<Surah> onPlay;

  const _SurahTile({required this.surah, required this.onPlay});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [AppColors.cardShadow],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => onPlay(surah),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.green.withOpacity(0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.green.withOpacity(0.35),
                    ),
                  ),
                  child: Text(
                    toAr(surah.number),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.greenDark,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'سورة ${surah.name}',
                        textAlign: TextAlign.right,
                        style: AppText.rowTitle,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${toAr(surah.ayahs)} آية • ${surah.typeLabel}',
                        textAlign: TextAlign.right,
                        style: AppText.small,
                      ),
                    ],
                  ),
                ),
                _DownloadButton(number: surah.number),
                const SizedBox(width: 4),
                _FavoriteButton(number: surah.number),
                IconButton(
                  tooltip: 'المصحف',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MushafScreen(surahNumber: surah.number),
                    ),
                  ),
                  icon: const Icon(Icons.menu_book,
                      color: AppColors.subtitle, size: 25),
                ),
                const Icon(
                  Icons.chevron_left,
                  color: AppColors.subtitle,
                  size: 24,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  final int number;
  const _FavoriteButton({required this.number});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: PrefsService.favoritesVersion,
      builder: (context, _, __) {
        final fav = PrefsService.isFavorite(number);
        return IconButton(
          onPressed: () => PrefsService.toggleFavorite(number),
          icon: Icon(
            fav ? Icons.star : Icons.star_border,
            color: fav ? const Color(0xFFC9A227) : AppColors.subtitle,
            size: 26,
          ),
        );
      },
    );
  }
}

class _DownloadButton extends StatelessWidget {
  final int number;
  const _DownloadButton({required this.number});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: DownloadService.instance,
      builder: (context, _) {
        final dl = DownloadService.instance;
        if (dl.isDownloading(number)) {
          return const SizedBox(
            width: 38,
            height: 38,
            child: Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.green,
              ),
            ),
          );
        }
        if (dl.isDownloaded(number)) {
          return IconButton(
            onPressed: () => _confirmDelete(context, dl),
            icon: const Icon(Icons.check_circle,
                color: AppColors.green, size: 25),
            tooltip: 'محفوظة — اضغط للحذف',
          );
        }
        return IconButton(
          onPressed: () => dl.download(number),
          icon: const Icon(Icons.download_outlined,
              color: AppColors.subtitle, size: 25),
          tooltip: 'تحميل',
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, DownloadService dl) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف التحميل'),
        content: const Text(
          'هل تريد حذف هذه السورة من التحميلات؟',
          textAlign: TextAlign.right,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              dl.delete(number);
              Navigator.of(context).pop();
            },
            child: const Text(
              'حذف',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }
}
