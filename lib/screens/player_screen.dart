import 'package:flutter/material.dart';

import '../data/surahs.dart';
import '../services/download_service.dart';
import '../services/player_service.dart';
import '../services/prefs_service.dart';
import '../theme/app_theme.dart';
import '../utils.dart';
import 'mushaf_screen.dart';

/// شاشة التشغيل الكاملة: تحكّم بالسورة الحالية + تقدّم + تحميل + مفضلة
class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  Duration? _seekPreview;

  void _openSleepSheet(BuildContext context, PlayerService player) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.cardSoft,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text(
              'مؤقّت الإيقاف',
              style: AppText.rowTitle.copyWith(fontSize: 18),
            ),
            if (player.sleepActive)
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 2),
                child: Text(
                  player.stopAtSleepEnd
                      ? 'سيتوقف عند نهاية السورة الحالية'
                      : 'سيتوقف خلال ${_fmtSleep(player.sleepRemaining)}',
                  style: AppText.small.copyWith(color: AppColors.terracotta),
                ),
              ),
            const SizedBox(height: 4),
            for (final m in const [15, 30, 45, 60])
              ListTile(
                leading:
                    const Icon(Icons.schedule, color: AppColors.greenDark),
                title: Text('$m دقيقة', textAlign: TextAlign.right),
                onTap: () {
                  player.setSleepMinutes(m);
                  Navigator.of(ctx).pop();
                },
              ),
            ListTile(
              leading:
                  const Icon(Icons.music_off, color: AppColors.greenDark),
              title: const Text('عند نهاية السورة',
                  textAlign: TextAlign.right),
              onTap: () {
                player.setSleepAtSurahEnd(true);
                Navigator.of(ctx).pop();
              },
            ),
            if (player.sleepActive)
              ListTile(
                leading: const Icon(Icons.close, color: AppColors.terracotta),
                title: const Text('إلغاء المؤقّت', textAlign: TextAlign.right),
                onTap: () {
                  player.cancelSleep();
                  Navigator.of(ctx).pop();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  String _fmtSleep(Duration? d) {
    if (d == null) return '';
    final m = d.inMinutes;
    if (m < 1) return 'أقل من دقيقة';
    return '$m دقيقة';
  }

  @override
  Widget build(BuildContext context) {
    final player = PlayerService.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('التشغيل الآن'),
        actions: [
          ListenableBuilder(
            listenable: player,
            builder: (context, _) {
              final active = player.sleepActive;
              return IconButton(
                tooltip: 'مؤقّت الإيقاف',
                onPressed: () => _openSleepSheet(context, player),
                icon: Icon(
                  active ? Icons.timer : Icons.timer_outlined,
                  color: active ? AppColors.terracotta : AppColors.title,
                  size: 26,
                ),
              );
            },
          ),
          ListenableBuilder(
            listenable: player,
            builder: (context, _) {
              final number = player.surah;
              if (number == null) return const SizedBox.shrink();
              return IconButton(
                tooltip: 'المصحف — متابعة التلاوة',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MushafScreen(surahNumber: number),
                  ),
                ),
                icon: const Icon(Icons.menu_book,
                    color: AppColors.title, size: 25),
              );
            },
          ),
          ListenableBuilder(
            listenable: player,
            builder: (context, _) {
              final number = player.surah;
              if (number == null) return const SizedBox.shrink();
              return ValueListenableBuilder<int>(
                valueListenable: PrefsService.favoritesVersion,
                builder: (context, _, __) {
                  final fav = PrefsService.isFavorite(number);
                  return IconButton(
                    onPressed: () => PrefsService.toggleFavorite(number),
                    icon: Icon(
                      fav ? Icons.star : Icons.star_border,
                      color: fav ? const Color(0xFFC9A227) : AppColors.title,
                      size: 27,
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListenableBuilder(
        listenable: player,
        builder: (context, _) {
          final number = player.surah;
          if (number == null) {
            return const Center(
              child: Text('اختر سورة للاستماع', style: AppText.sub),
            );
          }
          final surah = surahs[number - 1];
          final duration = player.duration;

          return ListView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 34),
            children: [
              // لوحة التلاوة بالزخرفة وصورة القارئ
              Container(
                height: 230,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [AppColors.heroStart, AppColors.heroEnd],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [AppColors.softShadow],
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: Container(
                        width: 140,
                        height: 176,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: const [AppColors.cardShadow],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child:
                              Image.asset('assets/reciter.jpg', fit: BoxFit.cover),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'سورة ${surah.name}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.title,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'الشيخ محمد صديق المنشاوي • ${player.style.label}',
                textAlign: TextAlign.center,
                style: AppText.sub,
              ),
              const SizedBox(height: 8),
              Text(
                '${toAr(surah.ayahs)} آية • ${surah.typeLabel}',
                textAlign: TextAlign.center,
                style: AppText.small,
              ),
              const SizedBox(height: 20),

              // شريط التقدّم
              StreamBuilder<Duration>(
                stream: player.positionStream,
                builder: (context, snapshot) {
                  final position = _seekPreview ?? snapshot.data ?? Duration.zero;
                  final totalMs = duration.inMilliseconds;
                  final maxMs =
                      totalMs > 0 ? totalMs.toDouble() : 1.0;
                  final value = position.inMilliseconds
                      .clamp(0, totalMs > 0 ? totalMs : 1)
                      .toDouble();
                  return Column(
                    children: [
                      Slider(
                        value: value > maxMs ? maxMs : value,
                        max: maxMs,
                        onChanged: (v) =>
                            setState(() => _seekPreview = Duration(milliseconds: v.round())),
                        onChangeEnd: (v) async {
                          final target = Duration(milliseconds: v.round());
                          _seekPreview = null;
                          await player.seek(target);
                          if (mounted) setState(() {});
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          children: [
                            Text(formatDuration(position), style: AppText.small),
                            const Spacer(),
                            Text(
                              formatDuration(duration),
                              style: AppText.small,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),

              // أزرار التحكّم
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _SpeedChip(player: player),
                  const SizedBox(width: 14),
                  IconButton(
                    onPressed: player.previous,
                    iconSize: 38,
                    color: AppColors.title,
                    icon: const Icon(Icons.skip_previous),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: player.toggle,
                    child: Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        color: AppColors.terracotta,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.terracotta.withOpacity(0.4),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Icon(
                        player.isPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                        size: 42,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: player.next,
                    iconSize: 38,
                    color: AppColors.title,
                    icon: const Icon(Icons.skip_next),
                  ),
                  const SizedBox(width: 14),
                  _PlayerDownloadButton(number: number),
                ],
              ),
              const SizedBox(height: 22),

              // السورة التالية
              if (number < 114)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.queue_music,
                          color: AppColors.greenDark, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'التالي: سورة ${surahs[number].name}',
                          textAlign: TextAlign.right,
                          style: AppText.sub,
                        ),
                      ),
                      GestureDetector(
                        onTap: player.next,
                        child: const Text(
                          'تشغيل',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.greenDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SpeedChip extends StatelessWidget {
  final PlayerService player;
  const _SpeedChip({required this.player});

  static const _speeds = [0.75, 1.0, 1.25, 1.5];

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        final current = player.speed;
        final index = _speeds.indexWhere((s) => (s - current).abs() < 0.01);
        final next = _speeds[(index + 1) % _speeds.length];
        player.setSpeed(next);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.pillBorder),
        ),
        child: Text(
          '${player.speed}x',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.greenDark,
          ),
        ),
      ),
    );
  }
}

class _PlayerDownloadButton extends StatelessWidget {
  final int number;
  const _PlayerDownloadButton({required this.number});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: DownloadService.instance,
      builder: (context, _) {
        final dl = DownloadService.instance;
        if (dl.isDownloading(number)) {
          return const SizedBox(
            width: 44,
            height: 44,
            child: Padding(
              padding: EdgeInsets.all(10),
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.green,
              ),
            ),
          );
        }
        final done = dl.isDownloaded(number);
        return GestureDetector(
          onTap: done ? null : () => dl.download(number),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.pillBorder),
            ),
            child: Icon(
              done ? Icons.check_circle : Icons.download_outlined,
              color: done ? AppColors.green : AppColors.subtitle,
              size: 24,
            ),
          ),
        );
      },
    );
  }
}
