// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_download_manager.dart';
import 'audio_manager_screen.dart' show kSelectedReciterKey;
import 'reciter_registry.dart';

/// Plays one ayah (and optionally continues to the end of the surah) in the
/// reciter chosen by the user. Uses the downloaded file when present, otherwise
/// streams the same file from EveryAyah. Nothing runs unless the user taps play.
const _kRepeatKey = 'ayah_repeat_count';

class AyahAudio {
  AyahAudio._();
  static final AyahAudio instance = AyahAudio._();

  final AudioDownloadManager _manager = AudioDownloadManager();
  AudioPlayer? _player;
  final ValueNotifier<int?> playingKey = ValueNotifier<int?>(null);

  static int keyOf(int surah, int ayah) => surah * 1000 + ayah;

  Future<Reciter> selectedReciter() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(kSelectedReciterKey);
    return kReciters.firstWhere(
      (r) => r.id == id,
      orElse: () => kReciters.first,
    );
  }

  Future<void> saveReciter(Reciter r) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kSelectedReciterKey, r.id);
  }

  Future<AudioSource> _source(Reciter r, int surah, int ayah) async {
    final f = await _manager.ayahFile(r, surah, ayah);
    if (await f.exists() && await f.length() > 0) {
      return AudioSource.file(f.path);
    }
    return AudioSource.uri(Uri.parse(r.urlFor(surah, ayah)));
  }

  /// Plays [surah]:[ayah]; with [continueToEnd] keeps going to the surah's end.
  Future<void> play(
    Reciter r,
    int surah,
    int ayah, {
    bool continueToEnd = false,
    int repeat = 1,
  }) async {
    await stop();
    final player = AudioPlayer();
    _player = player;
    final last = continueToEnd ? kAyahCounts[surah - 1] : ayah;
    final sources = <AudioSource>[];
    final times = repeat <= 0 ? 1 : repeat;
    for (var a = ayah; a <= last; a++) {
      final src = await _source(r, surah, a);
      for (var k = 0; k < times; k++) {
        sources.add(src);
      }
    }
    playingKey.value = keyOf(surah, ayah);
    player.currentIndexStream.listen((i) {
      if (i != null && identical(_player, player)) {
        playingKey.value = keyOf(surah, ayah + i ~/ times);
      }
    });
    player.processingStateStream.listen((s) {
      if (s == ProcessingState.completed && identical(_player, player)) {
        playingKey.value = null;
      }
    });
    try {
      await player.setAudioSource(ConcatenatingAudioSource(children: sources));
      if (repeat <= 0) await player.setLoopMode(sources.length == 1 ? LoopMode.one : LoopMode.all);
      await player.play();
    } catch (_) {
      if (identical(_player, player)) playingKey.value = null;
      rethrow;
    }
  }

  Future<void> stop() async {
    final p = _player;
    _player = null;
    playingKey.value = null;
    await p?.dispose();
  }
}

/// Sheet section: reciter picker + play / stop for one ayah.
class AyahAudioSection extends StatefulWidget {
  const AyahAudioSection({super.key, required this.surah, required this.ayah});
  final int surah;
  final int ayah;

  @override
  State<AyahAudioSection> createState() => _AyahAudioSectionState();
}

class _AyahAudioSectionState extends State<AyahAudioSection> {
  Reciter _reciter = kReciters.first;
  bool _continue = false;
  int _repeat = 1;

  @override
  void initState() {
    super.initState();
    AyahAudio.instance.selectedReciter().then((r) {
      if (mounted) setState(() => _reciter = r);
    });
    SharedPreferences.getInstance().then((prefs) {
      final v = prefs.getInt(_kRepeatKey);
      if (v != null && mounted) setState(() => _repeat = v);
    });
  }

  Future<void> _toggle(bool playing) async {
    if (playing) {
      await AyahAudio.instance.stop();
      return;
    }
    try {
      await AyahAudio.instance.play(
        _reciter,
        widget.surah,
        widget.ayah,
        continueToEnd: _continue,
        repeat: _repeat,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'تعذّر تشغيل التلاوة. تأكد من الاتصال أو نزّل السورة من «التلاوات».',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ValueListenableBuilder<int?>(
          valueListenable: AyahAudio.instance.playingKey,
          builder: (context, key, _) {
            final playing = key == AyahAudio.keyOf(widget.surah, widget.ayah);
            return ListTile(
              leading: Icon(
                playing
                    ? Icons.stop_circle_outlined
                    : Icons.play_circle_fill_rounded,
              ),
              title: Text(playing ? 'إيقاف التلاوة' : 'استمع لهذه الآية'),
              subtitle: Text(_reciter.nameAr),
              onTap: () => _toggle(playing),
            );
          },
        ),
        SwitchListTile(
          secondary: const Icon(Icons.queue_music_rounded),
          title: const Text('أكمل للآيات التالية'),
          value: _continue,
          onChanged: (v) => setState(() => _continue = v),
        ),
        ListTile(
          leading: const Icon(Icons.repeat_rounded),
          title: const Text('التكرار'),
          trailing: DropdownButton<int>(
            value: _repeat,
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: 1, child: Text('مرة واحدة')),
              DropdownMenuItem(value: 2, child: Text('٢ مرات')),
              DropdownMenuItem(value: 3, child: Text('٣ مرات')),
              DropdownMenuItem(value: 4, child: Text('٤ مرات')),
              DropdownMenuItem(value: 5, child: Text('٥ مرات')),
              DropdownMenuItem(value: 10, child: Text('١٠ مرات')),
              DropdownMenuItem(value: 0, child: Text('بلا توقف')),
            ],
            onChanged: (v) async {
              if (v == null) return;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setInt(_kRepeatKey, v);
              if (mounted) setState(() => _repeat = v);
            },
          ),
        ),
        ListTile(
          leading: const Icon(Icons.record_voice_over_outlined),
          title: const Text('القارئ'),
          trailing: DropdownButton<String>(
            value: _reciter.id,
            underline: const SizedBox.shrink(),
            items: [
              for (final r in kReciters)
                DropdownMenuItem(
                  value: r.id,
                  child: Text(r.nameAr, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) async {
              final r = kReciters.firstWhere((x) => x.id == id);
              await AyahAudio.instance.saveReciter(r);
              if (mounted) setState(() => _reciter = r);
            },
          ),
        ),
      ],
    );
  }
}
