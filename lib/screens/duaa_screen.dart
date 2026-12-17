import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../data/duas.dart';
import '../theme/app_theme.dart';
import '../utils.dart';

/// دعاء صوتي أضافه المستخدم من جهازه — يُحفظ داخل التطبيق ويعمل دون إنترنت
class _ImportedDua {
  final String title;
  final String path;
  const _ImportedDua(this.title, this.path);
}

/// شاشة الأدعية والأذكار — تسجيلات مدمجة + أدعية صوتية تضيفها من جهازك
class DuaaScreen extends StatefulWidget {
  const DuaaScreen({super.key});

  @override
  State<DuaaScreen> createState() => _DuaaScreenState();
}

class _DuaaScreenState extends State<DuaaScreen> {
  final AudioPlayer _player = AudioPlayer();
  int? _playingIndex;
  bool _busy = false;
  List<_ImportedDua> _imported = [];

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
    _scan();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<Directory> _myDir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/my_duas');
    if (!await d.exists()) {
      await d.create(recursive: true);
    }
    return d;
  }

  Future<void> _scan() async {
    try {
      final dir = await _myDir();
      final list = <_ImportedDua>[];
      await for (final e in dir.list()) {
        if (e is File) {
          final name = e.uri.pathSegments.last;
          final title = name
              .replaceAll(RegExp(r'^\d+_'), '')
              .replaceAll(RegExp(r'\.[^.]+$'), '')
              .replaceAll('_', ' ')
              .trim();
          if (title.isNotEmpty) list.add(_ImportedDua(title, e.path));
        }
      }
      if (mounted) setState(() => _imported = list);
    } catch (_) {}
  }

  Future<void> _import() async {
    final res = await FilePicker.pickFiles(type: FileType.audio);
    if (res.isEmpty) return; // أُلغي الاختيار
    final src = res.single.path;
    if (src == null) return;
    try {
      final dir = await _myDir();
      final name = src.split('/').last;
      final dest =
          File('${dir.path}/${DateTime.now().millisecondsSinceEpoch}_$name');
      await File(src).copy(dest.path); // نسخة داخل التطبيق — أصلك يبقى في مكانه
      await _scan();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أُضيف الدعاء الصوتي ✓ يعمل دون إنترنت')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر نسخ الملف — جرّب ملفاً آخر')),
        );
      }
    }
  }

  Future<void> _deleteImported(int index) async {
    final imp = _imported[index];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الدعاء الصوتي'),
        content: Text('هل تريد حذف «${imp.title}» من التطبيق؟',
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
      if (_playingIndex != null && _playingIndex! >= duaAudios.length) {
        await _player.stop();
        _playingIndex = null;
      }
      try {
        await File(imp.path).delete();
      } catch (_) {}
      await _scan();
    }
  }

  /// الفهرس الموحّد:0..n-1 = التسجيلات المدمجة، ومنها فما فوق = ملفاتك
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
      if (index < duaAudios.length) {
        await _player.setAsset(duaAudios[index].asset);
      } else {
        final imp = _imported[index - duaAudios.length];
        await _player.setAudioSource(AudioSource.file(imp.path));
      }
      if (!mounted) return;
      setState(() => _playingIndex = index);
      await _player.play();
    } catch (_) {
      if (mounted) {
        setState(() {
          _playingIndex = null;
          _busy = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر تشغيل هذا الملف')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    '${toAr(duaAudios.length)} تسجيلات مدمجة + ${toAr(_imported.length)} من جهازك — كلها تعمل دون إنترنت',
                    textAlign: TextAlign.right,
                    style: AppText.sub.copyWith(color: AppColors.greenDark),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---------- أدعية صوتية من جهازك ----------
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.green,
                  borderRadius: BorderRadius.circular(13),
                ),
                child:
                    const Icon(Icons.audio_file, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'أدعية صوتية من جهازك',
                      textAlign: TextAlign.right,
                      style: AppText.rowTitle.copyWith(fontSize: 18),
                    ),
                    Text(
                      _imported.isEmpty
                          ? 'اضغط + واختر ملفاً صوتياً'
                          : '${toAr(_imported.length)} ملفات محفوظة',
                      textAlign: TextAlign.right,
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _import,
                tooltip: 'إضافة دعاء صوتي',
                icon: const Icon(Icons.add_circle,
                    color: AppColors.terracotta, size: 32),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_imported.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardSoft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'اختر أي ملف صوتي من هاتفك (mp3 أو m4a أو ogg...) — يُنسخ داخل التطبيق ويعمل دون إنترنت',
                textAlign: TextAlign.right,
                style: AppText.small,
              ),
            ),
          for (int j = 0; j < _imported.length; j++)
            _ImportedCard(
              title: _imported[j].title,
              isPlaying: _playingIndex == duaAudios.length + j,
              busy: _busy && _playingIndex == duaAudios.length + j,
              onTap: () => _toggle(duaAudios.length + j),
              onDelete: () => _deleteImported(j),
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

/// بطاقة ملف صوتي مضاف من الجهاز
class _ImportedCard extends StatelessWidget {
  final String title;
  final bool isPlaying;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _ImportedCard({
    required this.title,
    required this.isPlaying,
    required this.busy,
    required this.onTap,
    required this.onDelete,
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
          color: isPlaying
              ? AppColors.green
              : AppColors.green.withOpacity(0.4),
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
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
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
                  title,
                  textAlign: TextAlign.right,
                  style: AppText.rowTitle.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 2),
                Text(
                  'من ملفاتك • يعمل دون إنترنت',
                  textAlign: TextAlign.right,
                  style: AppText.small.copyWith(fontSize: 11.5),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onDelete,
            child: const Icon(Icons.delete_outline,
                color: AppColors.subtitle, size: 22),
          ),
        ],
      ),
    );
  }
}

/// قسم الأذكار الصوتية المدمجة — تشغيل مباشر دون إنترنت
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
                child:
                    const Icon(Icons.graphic_eq, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'أذكار بالصوت المدمجة',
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
          color: isPlaying
              ? AppColors.terracotta
              : AppColors.terracotta.withOpacity(0.35),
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
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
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
