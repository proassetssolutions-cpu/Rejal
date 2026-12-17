import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../data/duas.dart';
import '../services/prefs_service.dart';
import '../theme/app_theme.dart';
import '../utils.dart';

/// شاشة الأدعية والأذكار — تسجيلات صوتية تعمل دون إنترنت + أدعية تضيفها من جهازك
class DuaaScreen extends StatefulWidget {
  const DuaaScreen({super.key});

  @override
  State<DuaaScreen> createState() => _DuaaScreenState();
}

class _DuaaScreenState extends State<DuaaScreen> {
  final AudioPlayer _player = AudioPlayer();
  int? _playingIndex;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() {
        _busy = state.processingState == ProcessingState.buffering ||
            state.processingState == ProcessingState.loading;
        if (state.processingState == ProcessingState.completed) {
          _playingIndex = null;
        }
      });
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle(int index) async {
    if (_playingIndex == index) {
      if (_player.playing) {
        await _player.pause();
      } else {
        await _player.play();
      }
      return;
    }
    try {
      setState(() => _busy = true);
      await _player.setAsset(duaAudios[index].asset);
      if (!mounted) return;
      setState(() => _playingIndex = index);
      await _player.play();
    } catch (_) {
      if (mounted) {
        setState(() {
          _playingIndex = null;
          _busy = false;
        });
      }
    }
  }

  Future<void> _addDuaa() async {
    final titleCtrl = TextEditingController();
    final textCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة دعاء من جهازك'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              textAlign: TextAlign.right,
              decoration: const InputDecoration(
                labelText: 'العنوان (مثال: دعاء السفر)',
                labelStyle: AppText.sub,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textCtrl,
              textAlign: TextAlign.right,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'نص الدعاء',
                labelStyle: AppText.sub,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final t = titleCtrl.text.trim();
      final x = textCtrl.text.trim();
      if (t.isNotEmpty && x.isNotEmpty) {
        await PrefsService.addCustomDua(t, x);
        if (mounted) setState(() {});
      }
    }
    titleCtrl.dispose();
    textCtrl.dispose();
  }

  Future<void> _deleteDuaa(int index) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الدعاء'),
        content: const Text('هل تريد حذف هذا الدعاء من قائمتك؟',
            textAlign: TextAlign.right),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حذف', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await PrefsService.removeCustomDua(index);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final custom = PrefsService.customDuas;
    return Scaffold(
      appBar: AppBar(title: const Text('الأدعية والأذكار')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.green.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.offline_bolt, color: AppColors.greenDark),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${toAr(duaAudios.length)} تسجيلات أذكار وأدعية — تعمل دون إنترنت',
                    textAlign: TextAlign.right,
                    style: AppText.sub.copyWith(color: AppColors.greenDark),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---------- أدعية تضيفها من جهازك ----------
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.green,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.edit_note, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'أدعية تضيفها من جهازك',
                      textAlign: TextAlign.right,
                      style: AppText.rowTitle.copyWith(fontSize: 18),
                    ),
                    Text(
                      custom.isEmpty
                          ? 'اضغط + لكتابة دعاءك'
                          : '${toAr(custom.length)} أدعية محفوظة',
                      textAlign: TextAlign.right,
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _addDuaa,
                tooltip: 'إضافة دعاء',
                icon: const Icon(Icons.add_circle,
                    color: AppColors.terracotta, size: 32),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < custom.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                border:
                    Border.all(color: AppColors.green.withOpacity(0.45), width: 1.2),
                boxShadow: const [AppColors.cardShadow],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          custom[i]['t'] ?? '',
                          textAlign: TextAlign.right,
                          style: AppText.rowTitle.copyWith(fontSize: 16),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _deleteDuaa(i),
                        child: const Icon(Icons.delete_outline,
                            color: AppColors.subtitle, size: 22),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    custom[i]['x'] ?? '',
                    textAlign: TextAlign.right,
                    style: AppText.sub.copyWith(height: 1.7),
                  ),
                ],
              ),
            ),
          if (custom.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'اكتب دعاءك بخطوتك: العنوان + النص، ويحفظ في جهازك وحده',
                textAlign: TextAlign.right,
                style: AppText.small,
              ),
            ),
          const SizedBox(height: 22),

          _AudioSection(
            playingIndex: _playingIndex,
            busy: _busy,
            onToggle: _toggle,
          ),
        ],
      ),
    );
  }
}

/// قسم الأذكار الصوتية — تشغيل مباشر من داخل التطبيق دون إنترنت
class _AudioSection extends StatelessWidget {
  final int? playingIndex;
  final bool busy;
  final ValueChanged<int> onToggle;

  const _AudioSection({
    required this.playingIndex,
    required this.busy,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.terracotta,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.graphic_eq, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'أذكار بالصوت',
                      textAlign: TextAlign.right,
                      style: AppText.rowTitle.copyWith(fontSize: 18),
                    ),
                    Text(
                      'مختارة بعناية • ${toAr(duaAudios.length)} تسجيلات',
                      textAlign: TextAlign.right,
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF2C2616),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '🔊 تسجيلات صوتية مختارة — تُشغَّل داخل التطبيق دون إنترنت',
              textAlign: TextAlign.right,
              style: AppText.small.copyWith(fontSize: 12.5),
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < duaAudios.length; i++)
            _AudioCard(
              audio: duaAudios[i],
              index: i,
              isPlaying: playingIndex == i,
              busy: busy && playingIndex == i,
              onTap: () => onToggle(i),
            ),
        ],
      ),
    );
  }
}

class _AudioCard extends StatelessWidget {
  final DuaaAudio audio;
  final int index;
  final bool isPlaying;
  final bool busy;
  final VoidCallback onTap;

  const _AudioCard({
    required this.audio,
    required this.index,
    required this.isPlaying,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPlaying ? AppColors.terracotta : AppColors.terracotta.withOpacity(0.35),
          width: isPlaying ? 1.8 : 1.2,
        ),
        boxShadow: const [AppColors.cardShadow],
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(26),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: isPlaying ? AppColors.terracotta : AppColors.green,
                shape: BoxShape.circle,
              ),
              child: busy
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  audio.title,
                  textAlign: TextAlign.right,
                  style: AppText.rowTitle.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 2),
                Text(
                  '${audio.subtitle} • ${audio.source}',
                  textAlign: TextAlign.right,
                  style: AppText.small.copyWith(fontSize: 11.5),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              Icon(
                Icons.schedule,
                size: 14,
                color: AppColors.subtitle,
              ),
              const SizedBox(height: 2),
              Text(
                audio.duration,
                style: AppText.small.copyWith(fontSize: 11.5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
