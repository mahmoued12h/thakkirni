// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/localization/app_strings.dart';
import '../quran/domain/surah_meta.dart';
import 'audio_download_manager.dart';
import 'reciter_registry.dart';

const kSelectedReciterKey = 'audio_selected_reciter';

/// Reciters list: choose, download per surah, delete, and see the credit line.
class AudioManagerScreen extends StatefulWidget {
  const AudioManagerScreen({super.key});

  @override
  State<AudioManagerScreen> createState() => _AudioManagerScreenState();
}

class _AudioManagerScreenState extends State<AudioManagerScreen> {
  final _manager = AudioDownloadManager();
  String? _selected;
  final Map<String, int> _bytes = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _selected = prefs.getString(kSelectedReciterKey);
    for (final r in kReciters) {
      _bytes[r.id] = await _manager.reciterBytes(r);
    }
    if (mounted) setState(() {});
  }

  String _mb(int b) => b == 0 ? 'لا تنزيلات' : '${(b / (1024 * 1024)).toStringAsFixed(0)} ميجا';

  Future<void> _select(Reciter r) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kSelectedReciterKey, r.id);
    setState(() => _selected = r.id);
  }

  Future<void> _deleteAll(Reciter r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('حذف كل تنزيلات هذا القارئ؟'),
        content: Text(r.nameAr),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حذف')),
        ],
      ),
    );
    if (ok == true) {
      await _manager.deleteReciter(r);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(appText(context, 'التلاوات', 'Recitations'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('نزّل التلاوة سورةً سورة لتسمعها دون اتصال. لا يُنزَّل شيء إلا بطلبك، ويمكنك حذفه في أي وقت.'),
          const SizedBox(height: 12),
          for (final r in kReciters)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(_selected == r.id ? Icons.radio_button_checked : Icons.radio_button_off),
                        const SizedBox(width: 8),
                        Expanded(child: Text(r.nameAr, style: Theme.of(context).textTheme.titleMedium)),
                        Text(_mb(_bytes[r.id] ?? 0), style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                    if (r.note != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(r.note!, style: Theme.of(context).textTheme.bodySmall)),
                    Padding(padding: const EdgeInsets.only(top: 6), child: Text(creditLine(r), style: Theme.of(context).textTheme.bodySmall)),
                    Row(
                      children: [
                        TextButton(onPressed: () => _select(r), child: const Text('اختر هذا القارئ')),
                        TextButton(
                          onPressed: () async {
                            await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReciterSurahsScreen(reciter: r, manager: _manager)));
                            _load();
                          },
                          child: const Text('السور'),
                        ),
                        if ((_bytes[r.id] ?? 0) > 0) TextButton(onPressed: () => _deleteAll(r), child: const Text('حذف الكل')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ReciterSurahsScreen extends StatefulWidget {
  const ReciterSurahsScreen({super.key, required this.reciter, required this.manager});
  final Reciter reciter;
  final AudioDownloadManager manager;

  @override
  State<ReciterSurahsScreen> createState() => _ReciterSurahsScreenState();
}

class _ReciterSurahsScreenState extends State<ReciterSurahsScreen> {
  Set<int> _have = {};
  final Map<int, double> _progress = {};
  final Map<int, CancelToken> _tokens = {};
  AudioPlayer? _player;
  int? _playing;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    for (final t in _tokens.values) {
      t.cancel();
    }
    _player?.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final s = await widget.manager.downloadedSurahs(widget.reciter);
    if (mounted) setState(() => _have = s);
  }

  Future<void> _download(int surah) async {
    final token = CancelToken();
    _tokens[surah] = token;
    setState(() => _progress[surah] = 0);
    try {
      await widget.manager.downloadSurah(
        widget.reciter,
        surah,
        cancel: token,
        onProgress: (d, t) {
          if (mounted) setState(() => _progress[surah] = d / t);
        },
      );
    } catch (_) {
      if (mounted && !token.isCancelled) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر إكمال التنزيل. تأكد من الاتصال وحاول مرة أخرى.')));
      }
    }
    _tokens.remove(surah);
    if (mounted) setState(() => _progress.remove(surah));
    await _refresh();
  }

  Future<void> _play(int surah) async {
    await _player?.dispose();
    final player = AudioPlayer();
    _player = player;
    final sources = <AudioSource>[];
    for (var a = 1; a <= kAyahCounts[surah - 1]; a++) {
      sources.add(AudioSource.file((await widget.manager.ayahFile(widget.reciter, surah, a)).path));
    }
    setState(() => _playing = surah);
    try {
      await player.setAudioSource(ConcatenatingAudioSource(children: sources));
      player.processingStateStream.listen((s) {
        if (s == ProcessingState.completed && mounted) setState(() => _playing = null);
      });
      await player.play();
    } catch (_) {
      if (mounted) setState(() => _playing = null);
    }
  }

  Future<void> _stop() async {
    await _player?.stop();
    if (mounted) setState(() => _playing = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.reciter.nameAr, overflow: TextOverflow.ellipsis)),
      body: ListView.builder(
        itemCount: 114,
        itemBuilder: (context, i) {
          final s = i + 1;
          final have = _have.contains(s);
          final prog = _progress[s];
          return ListTile(
            title: Text('$s. ${kSurahMeta[i].name}'),
            subtitle: prog != null ? LinearProgressIndicator(value: prog) : Text(have ? 'محمّلة' : '${kAyahCounts[i]} آية'),
            trailing: prog != null
                ? IconButton(icon: const Icon(Icons.close), onPressed: () => _tokens[s]?.cancel())
                : have
                    ? Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          icon: Icon(_playing == s ? Icons.stop_circle_outlined : Icons.play_circle_outline),
                          onPressed: () => _playing == s ? _stop() : _play(s),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (_playing == s) await _stop();
                            await widget.manager.deleteSurah(widget.reciter, s);
                            await _refresh();
                          },
                        ),
                      ])
                    : IconButton(icon: const Icon(Icons.download_rounded), onPressed: () => _download(s)),
          );
        },
      ),
    );
  }
}
