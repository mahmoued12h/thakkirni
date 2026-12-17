// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/database/app_database.dart';
import '../audio/audio_download_manager.dart';
import '../audio/ayah_audio.dart';
import '../audio/reciter_registry.dart';
import '../quran/domain/surah_meta.dart';
import '../quran/presentation/quran_providers.dart';
import 'hifz_ayah_text.dart';
import 'hifz_logic.dart';
import 'hifz_reminder.dart';
import 'hifz_store.dart';
import 'tajweed.dart';
import 'tasmi_panel.dart';
import 'word_timing.dart';
import 'word_timings.dart';

/// Quran memorisation: pick a range, repeat each ayah and the range, leave a
/// silent gap to recite, hide words or the whole ayah to test yourself, and
/// keep a simple review list. Audio is the app's existing per-ayah reciters.
/// Everything stays on the device. Playback only runs while a session is
/// started by the user.
class HifzScreen extends ConsumerStatefulWidget {
  const HifzScreen({super.key});

  @override
  ConsumerState<HifzScreen> createState() => _HifzScreenState();
}

class _HifzScreenState extends ConsumerState<HifzScreen> {
  final _store = HifzStore();
  final _reminder = HifzReminder();
  final _manager = AudioDownloadManager();

  int _surah = 1;
  int _from = 1;
  int _to = 7;
  int _perAyah = 3;
  int _rounds = 5;
  bool _gap = true;
  double _speed = 1.0;
  HideMode _hide = HideMode.none;
  Reciter _reciter = kReciters.first;

  List<QuranAyah> _ayahs = const [];
  final Set<int> _revealed = {};
  Map<String, MemorisedAyah> _memorised = {};
  bool _reminderOn = false;
  (int, int) _reminderTime = (20, 0);

  bool _running = false;
  int _runId = 0;
  int _i = 0;
  int _k = 1;
  int _round = 1;
  int? _jumpTo;
  AudioPlayer? _player;

  /// How far into the current ayah the reciter is, 0..1. Drives the word
  /// highlight while a session runs.
  final ValueNotifier<double> _progress = ValueNotifier<double>(0);

  /// Tajweed colours for the ayah text. Loaded once from the bundled asset.
  TajweedIndex? _tajweed;
  bool _tajweedOn = true;

  /// Measured word timings per reciter, loaded on demand. Used while an ayah
  /// plays so the highlight follows the voice exactly.
  final Map<String, WordTimings> _timings = {};

  /// Length of the ayah that is playing, so progress can be turned into ms.
  int _durMs = 0;

  @override
  void initState() {
    super.initState();
    AyahAudio.instance.selectedReciter().then((r) {
      if (mounted) setState(() => _reciter = r);
      _loadTimings(r.id);
    });
    _reloadMemorised();
    _reminder.isOn().then((v) async {
      final t = await _reminder.time();
      if (mounted) {
        setState(() {
          _reminderOn = v;
          _reminderTime = t;
        });
      }
    });
    _loadAyahs();
    TajweedIndex.load().then((index) {
      if (mounted) setState(() => _tajweed = index);
    });

  }

  @override
  void dispose() {
    _runId++;
    _player?.dispose();
    _progress.dispose();
    super.dispose();
  }

  Future<void> _reloadMemorised() async {
    final m = await _store.load();
    if (mounted) setState(() => _memorised = m);
  }

  Future<void> _loadAyahs() async {
    final all = await ref.read(quranRepositoryProvider).getChapterAyahs(_surah);
    if (!mounted) return;
    setState(() {
      _ayahs = all
          .where((a) => a.ayahNumber >= _from && a.ayahNumber <= _to)
          .toList();
      _revealed.clear();
      _i = 0;
    });
  }

  void _setSurah(int s) {
    _stop();
    setState(() {
      _surah = s;
      _from = 1;
      _to = kAyahCounts[s - 1].clamp(1, 10);
    });
    _loadAyahs();
  }

  void _setRange(int from, int to) {
    _stop();
    setState(() {
      _from = from;
      _to = to < from ? from : to;
    });
    _loadAyahs();
  }

  void _stop() {
    _runId++;
    _jumpTo = null;
    final p = _player;
    _player = null;
    p?.dispose();
    if (_running && mounted) setState(() => _running = false);
  }

  Future<AudioSource> _source(int ayah) async {
    final f = await _manager.ayahFile(_reciter, _surah, ayah);
    if (await f.exists() && await f.length() > 0) {
      return AudioSource.file(f.path);
    }
    return AudioSource.uri(Uri.parse(_reciter.urlFor(_surah, ayah)));
  }

  Future<bool> _wait(int ms, int token) async {
    var left = ms;
    while (left > 0) {
      if (_runId != token || _jumpTo != null) return false;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      left -= 100;
    }
    return _runId == token && _jumpTo == null;
  }

  Future<void> _start() async {
    if (_ayahs.isEmpty) return;
    _stop();
    final token = ++_runId;
    final player = AudioPlayer();
    _player = player;
    setState(() {
      _running = true;
      _i = 0;
      _k = 1;
      _round = 1;
    });
    final posSub = player.positionStream.listen((p) {
      final d = player.duration;
      if (d == null || d.inMilliseconds <= 0) return;
      _progress.value = (p.inMilliseconds / d.inMilliseconds).clamp(0.0, 1.0);
    });
    try {
      while (_runId == token) {
        final ayah = _ayahs[_i].ayahNumber;
        final dur = await player.setAudioSource(await _source(ayah));
        _durMs = dur?.inMilliseconds ?? 0;
        _progress.value = 0;
        await player.setSpeed(_speed);
        await player.play();
        if (_runId != token) break;
        final jump = _jumpTo;
        if (jump != null) {
          _jumpTo = null;
          setState(() {
            _i = jump;
            _k = 1;
          });
          continue;
        }
        if (_gap) {
          final ms = ((dur?.inMilliseconds ?? 4000) / _speed).round() + 500;
          if (!await _wait(ms, token)) {
            final j = _jumpTo;
            if (j != null) {
              _jumpTo = null;
              setState(() {
                _i = j;
                _k = 1;
              });
            }
            continue;
          }
        }
        var i = _i;
        var k = _k + 1;
        var round = _round;
        if (k > _perAyah) {
          k = 1;
          i++;
        }
        if (i >= _ayahs.length) {
          i = 0;
          round++;
          if (_rounds != 0 && round > _rounds) break;
        }
        if (!mounted) return;
        setState(() {
          _i = i;
          _k = k;
          _round = round;
        });
      }
    } catch (_) {
      if (mounted && _runId == token) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
            'تعذّر تشغيل التلاوة. تأكد من الاتصال أو نزّل السورة من «التلاوات».',
          ),
        ));
      }
    } finally {
      await posSub.cancel();
      _progress.value = 0;
      if (identical(_player, player)) {
        _player = null;
        await player.dispose();
        if (mounted) setState(() => _running = false);
      }
    }
  }

  void _skip(int delta) {
    if (!_running) return;
    final target = (_i + delta).clamp(0, _ayahs.length - 1);
    _jumpTo = target;
    _player?.stop();
  }

  Future<void> _pickReciter() async {
    final r = await showDialog<Reciter>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('القارئ'),
        children: [
          for (final x in kReciters)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, x),
              child: Text(x.nameAr),
            ),
        ],
      ),
    );
    if (r == null) return;
    _stop();
    await AyahAudio.instance.saveReciter(r);
    if (mounted) setState(() => _reciter = r);
    _loadTimings(r.id);
  }

  Future<int?> _pickNumber(String title, int max, int current) {
    return showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: [
          SizedBox(
            width: 240,
            height: 320,
            child: ListView.builder(
              itemCount: max,
              itemBuilder: (_, i) => ListTile(
                dense: true,
                selected: i + 1 == current,
                title: Text('${i + 1}'),
                onTap: () => Navigator.pop(ctx, i + 1),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickSurah() async {
    final s = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('السورة'),
        children: [
          SizedBox(
            width: 280,
            height: 400,
            child: ListView.builder(
              itemCount: 114,
              itemBuilder: (_, i) => ListTile(
                dense: true,
                selected: i + 1 == _surah,
                title: Text('${i + 1}. ${kSurahMeta[i].name}'),
                onTap: () => Navigator.pop(ctx, i + 1),
              ),
            ),
          ),
        ],
      ),
    );
    if (s != null) _setSurah(s);
  }

  Future<void> _openTasmi() async {
    if (_ayahs.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => TasmiPanel(
        ayahs: _ayahs,
        initialIndex: _i,
        surahName: kSurahMeta[_surah - 1].name,
      ),
    );
  }

  Future<void> _mark() async {
    await _store.markRange(_surah, _from, _to);
    await _reloadMemorised();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('سُجّلت كمحفوظة، وستظهر في المراجعة غدًا.')),
    );
  }

  Future<void> _toggleReminder(bool on) async {
    await _reminder.set(on: on);
    if (mounted) setState(() => _reminderOn = on);
  }

  Future<void> _pickReminderTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _reminderTime.$1, minute: _reminderTime.$2),
    );
    if (t == null) return;
    await _reminder.set(on: _reminderOn, hour: t.hour, minute: t.minute);
    if (mounted) setState(() => _reminderTime = (t.hour, t.minute));
  }

  List<AyahRun> _dueRuns() {
    final today = epochDay(DateTime.now());
    return groupRuns(_memorised.values.where((m) => m.dueDay <= today));
  }

  Widget _ayahCard(int index, ThemeData theme) {
    final a = _ayahs[index];
    final revealed = _revealed.contains(index);
    final mask = hiddenWordMask(a.textUthmani, revealed ? HideMode.none : _hide);
    final words = a.textUthmani.trim().split(RegExp(r'\s+'));
    final current = _running && index == _i;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: current
            ? BorderSide(color: theme.colorScheme.primary, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _hide == HideMode.none
            ? null
            : () => setState(() {
                  if (!_revealed.add(index)) _revealed.remove(index);
                }),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: current
              ? ValueListenableBuilder<double>(
                  valueListenable: _progress,
                  builder: (context, p, _) =>
                      _ayahText(a, words, mask, p),
                )
              : _ayahText(a, words, mask, null),
        ),
      ),
    );
  }

  /// True when the running reciter has measured word timings, so the
  /// highlight follows the voice instead of being estimated.
  bool get _exactSync => _timings.containsKey(_reciter.id);

  void _loadTimings(String reciterId) {
    if (_timings.containsKey(reciterId)) return;
    if (!WordTimings.bundledReciters.contains(reciterId)) return;
    WordTimings.loadFor(reciterId).then((t) {
      if (t != null && mounted) setState(() => _timings[reciterId] = t);
    });
  }

  /// The ayah as text. When [progress] is not null the word being recited is
  /// highlighted: from the measured timings when this reciter has them,
  /// otherwise estimated from the ayah's duration and each word's length.
  Widget _ayahText(
      QuranAyah a, List<String> words, List<bool> mask, double? progress) {
    int active = -1;
    if (progress != null) {
      final spans = _exactSync
          ? _timings[_reciter.id]!.spansFor(_surah, a.ayahNumber)
          : null;
      if (spans != null && _durMs > 0) {
        active = wordIndexAtMs(spans, (progress * _durMs).round());
      } else {
        active = wordIndexAt(wordBoundaries(words), progress);
      }
    }
    return HifzAyahText(
      text: a.textUthmani,
      mask: mask,
      ayahNumber: a.ayahNumber,
      highlightIndex: active,
      tajweed: _tajweedOn
          ? (_tajweed?.runsFor(_surah, a.ayahNumber) ?? const [])
          : const [],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final due = _dueRuns();
    final surahName = kSurahMeta[_surah - 1].name;
    final marked = _memorised.length;
    return Scaffold(
      appBar: AppBar(title: const Text('حفظ القرآن')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('١. اختر المقطع', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ActionChip(label: Text('سورة $surahName'), onPressed: _pickSurah),
            ActionChip(
              label: Text('من آية $_from'),
              onPressed: () async {
                final v = await _pickNumber(
                    'من آية', kAyahCounts[_surah - 1], _from);
                if (v != null) _setRange(v, _to);
              },
            ),
            ActionChip(
              label: Text('إلى آية $_to'),
              onPressed: () async {
                final v = await _pickNumber(
                    'إلى آية', kAyahCounts[_surah - 1], _to);
                if (v != null) _setRange(_from, v);
              },
            ),
          ]),
          const SizedBox(height: 16),
          Text('٢. القارئ والتكرار', style: theme.textTheme.titleMedium),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.record_voice_over_outlined),
            title: Text(_reciter.nameAr),
            trailing: const Icon(Icons.chevron_left_rounded),
            onTap: _pickReciter,
          ),
          Row(children: [
            const Text('كل آية'),
            const SizedBox(width: 8),
            DropdownButton<int>(
              value: _perAyah,
              items: [
                for (final n in [1, 2, 3, 5, 7, 10])
                  DropdownMenuItem(value: n, child: Text('×$n')),
              ],
              onChanged: (v) => setState(() => _perAyah = v ?? 3),
            ),
            const SizedBox(width: 24),
            const Text('المقطع'),
            const SizedBox(width: 8),
            DropdownButton<int>(
              value: _rounds,
              items: [
                for (final n in [1, 3, 5, 10])
                  DropdownMenuItem(value: n, child: Text('×$n')),
                const DropdownMenuItem(value: 0, child: Text('بلا توقف')),
              ],
              onChanged: (v) => setState(() => _rounds = v ?? 5),
            ),
          ]),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('فاصل صامت لتسمّع بنفسك'),
            subtitle: const Text('بعد كل تلاوة بمدة الآية'),
            value: _gap,
            onChanged: (v) => setState(() => _gap = v),
          ),
          Wrap(spacing: 8, children: [
            for (final s in [0.75, 0.85, 1.0])
              ChoiceChip(
                label: Text('سرعة $s'),
                selected: _speed == s,
                onSelected: (_) => setState(() => _speed = s),
              ),
          ]),
          const SizedBox(height: 16),
          Text('٣. وضع الإخفاء', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            ChoiceChip(
              label: const Text('النص كامل'),
              selected: _hide == HideMode.none,
              onSelected: (_) => setState(() => _hide = HideMode.none),
            ),
            ChoiceChip(
              label: const Text('إخفاء كلمات'),
              selected: _hide == HideMode.words,
              onSelected: (_) => setState(() => _hide = HideMode.words),
            ),
            ChoiceChip(
              label: const Text('إخفاء الآية'),
              selected: _hide == HideMode.ayah,
              onSelected: (_) => setState(() => _hide = HideMode.ayah),
            ),
          ]),
          if (_hide != HideMode.none)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('اضغط على الآية لإظهارها وتصحيح التسميع.',
                  style: theme.textTheme.bodySmall),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تلوين أحكام التجويد'),
            subtitle: const Text(
                'يعرض موضع الحكم على الحروف. لا يحكم على تلاوتك ولا يصحّحها.'),
            value: _tajweedOn,
            onChanged: (v) => setState(() => _tajweedOn = v),
          ),
          if (_tajweedOn)
            const Padding(
              padding: EdgeInsets.only(top: 2, bottom: 8),
              child: TajweedLegend(compact: true),
            ),
          const SizedBox(height: 16),
          if (_ayahs.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text('نص المصحف غير جاهز بعد. افتح المصحف مرة ثم ارجع.'),
              ),
            )
          else ...[
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _running ? _stop : _start,
                  icon: Icon(_running
                      ? Icons.stop_rounded
                      : Icons.play_arrow_rounded),
                  label: Text(_running ? 'إيقاف' : 'ابدأ التكرار'),
                ),
              ),
              if (_running) ...[
                IconButton(
                    tooltip: 'الآية السابقة',
                    onPressed: () => _skip(-1),
                    icon: const Icon(Icons.skip_previous_rounded)),
                IconButton(
                    tooltip: 'الآية التالية',
                    onPressed: () => _skip(1),
                    icon: const Icon(Icons.skip_next_rounded)),
              ],
            ]),
            if (_running)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'الآية ${_ayahs[_i].ayahNumber} · تكرار $_k/$_perAyah · '
                  'المقطع $_round${_rounds == 0 ? '' : '/$_rounds'}'
                  '${_exactSync ? ' · تزامن دقيق مع الصوت (quran-align)' : ' · تزامن تقديري مع الصوت'}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 8),
            for (var i = 0; i < _ayahs.length; i++) _ayahCard(i, theme),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _mark,
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: const Text('حفظتها (أنا أقرّر)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _openTasmi,
              icon: const Icon(Icons.mic_none_rounded),
              label: const Text('تسميع بالصوت'),
            ),
          ],
          const SizedBox(height: 24),
          Text('متابعة الحفظ', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'المحفوظ: $marked آية. العلامة تضعها أنت والتطبيق لا يحكم على حفظك.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          if (due.isEmpty)
            const Text('لا مراجعات مستحقة اليوم.')
          else
            for (final r in due)
              Card(
                child: ListTile(
                  title: Text(
                      '${kSurahMeta[r.surah - 1].name} ${r.from}${r.to == r.from ? '' : '–${r.to}'}'),
                  subtitle: const Text('حان موعد المراجعة'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      tooltip: 'ابدأ',
                      icon: const Icon(Icons.play_circle_outline_rounded),
                      onPressed: () {
                        _stop();
                        setState(() {
                          _surah = r.surah;
                          _from = r.from;
                          _to = r.to;
                        });
                        _loadAyahs();
                      },
                    ),
                    IconButton(
                      tooltip: 'راجعتها',
                      icon: const Icon(Icons.done_all_rounded),
                      onPressed: () async {
                        await _store.reviewRange(r.surah, r.from, r.to);
                        await _reloadMemorised();
                      },
                    ),
                  ]),
                ),
              ),
          const Divider(height: 32),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تذكير يومي بالمراجعة'),
            subtitle: const Text('اختياري، مغلق افتراضيًا'),
            value: _reminderOn,
            onChanged: _toggleReminder,
          ),
          if (_reminderOn)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule_rounded),
              title: Text(
                  'الوقت ${_reminderTime.$1.toString().padLeft(2, '0')}:${_reminderTime.$2.toString().padLeft(2, '0')}'),
              onTap: _pickReminderTime,
            ),
          const SizedBox(height: 8),
          Text(
            'الصوت من قرّاء التطبيق الموجودين، ويُحمَّل مرة ثم يعمل بدون إنترنت. بدون تتبع. أداة مساعدة للحفظ وليست بديلًا عن المعلّم.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
