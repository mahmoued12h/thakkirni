// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/database/app_database.dart';
import 'tasmi_align.dart';
import 'tasmi_speech.dart';

/// Recite one ayah and see which of its words the phone heard.
///
/// Everything happens on the device with Android's own on-device recogniser.
/// The comparison is letters only: a word is either heard, missed or heard as
/// something else. It does not judge tajweed and it is not a teacher.
class TasmiPanel extends StatefulWidget {
  const TasmiPanel({
    super.key,
    required this.ayahs,
    required this.initialIndex,
    required this.surahName,
  });

  final List<QuranAyah> ayahs;
  final int initialIndex;
  final String surahName;

  @override
  State<TasmiPanel> createState() => _TasmiPanelState();
}

class _TasmiPanelState extends State<TasmiPanel> {
  final _speech = TasmiSpeech();
  StreamSubscription<TasmiEvent>? _sub;

  TasmiAvailability? _availability;
  late int _index = widget.initialIndex.clamp(0, widget.ayahs.length - 1);
  bool _recording = false;
  List<String> _heard = const [];
  TasmiResult? _result;
  TasmiUnavailable? _error;

  @override
  void initState() {
    super.initState();
    _sub = _speech.events.listen((e) {
      if (!mounted) return;
      setState(() {
        if (e.error != null) {
          _error = e.error;
          _recording = false;
          return;
        }
        _heard = e.words;
        if (e.isFinal) {
          _recording = false;
          _result = alignTasmi(_expectedWords, e.words);
        }
      });
    });
    _speech.availability().then((a) {
      if (mounted) setState(() => _availability = a);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _speech.dispose();
    super.dispose();
  }

  List<String> get _expectedWords =>
      _ayah.textUthmani.trim().split(RegExp(r'\s+'));

  QuranAyah get _ayah => widget.ayahs[_index];

  Future<void> _toggle() async {
    if (_recording) {
      await _speech.stop();
      if (mounted) setState(() => _recording = false);
      return;
    }
    final ok = await _speech.requestPermission();
    if (!ok) {
      if (mounted) {
        setState(() => _error = TasmiUnavailable.permissionDenied);
      }
      return;
    }
    setState(() {
      _recording = true;
      _error = null;
      _heard = const [];
      _result = null;
    });
    await _speech.start();
  }

  String _reasonText(TasmiUnavailable r) => switch (r) {
        TasmiUnavailable.androidVersion =>
          'التسميع بالصوت يحتاج أندرويد ١٢ أو أحدث.',
        TasmiUnavailable.noService =>
          'هذا الهاتف لا يوفّر تعرّفًا صوتيًا على الجهاز نفسه.',
        TasmiUnavailable.noArabicModel =>
          'نموذج العربية للتعرّف على الجهاز غير منزَّل. نزّله من إعدادات التعرّف الصوتي في الهاتف ثم أعد المحاولة.',
        TasmiUnavailable.permissionDenied =>
          'لم يُسمح باستخدام الميكروفون. يمكنك السماح به من إعدادات التطبيق.',
        TasmiUnavailable.other =>
          'تعذّر تشغيل الميكروفون الآن. أعد المحاولة.',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = _availability;
    final blocked = a != null && !a.available;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text('تسميع', style: theme.textTheme.titleLarge),
                  const Spacer(),
                  IconButton(
                    tooltip: 'إغلاق',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
              Text(
                'يعمل على هذا الجهاز فقط: الصوت لا يُرسل إلى أي خدمة ولا يُخزَّن تسجيل. '
                'يقارن الكلمات التي سمعها بنص الآية، ولا يحكم على التجويد ولا يصحّح التلاوة.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (blocked)
                Card(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '${_reasonText(a.reason ?? TasmiUnavailable.other)}'
                      '${a.detail != null && a.detail!.isNotEmpty ? '\n${a.detail}' : ''}',
                    ),
                  ),
                )
              else ...[
                DropdownButton<int>(
                  value: _index,
                  isExpanded: true,
                  items: [
                    for (var i = 0; i < widget.ayahs.length; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(
                          '${widget.surahName} · الآية ${widget.ayahs[i].ayahNumber}',
                        ),
                      ),
                  ],
                  onChanged: _recording
                      ? null
                      : (v) => setState(() {
                            _index = v ?? 0;
                            _result = null;
                            _heard = const [];
                            _error = null;
                          }),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Text(
                    _ayah.textUthmani,
                    textDirection: TextDirection.rtl,
                    style: theme.textTheme.titleMedium?.copyWith(height: 2.0),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: a == null ? null : _toggle,
                  icon: Icon(_recording
                      ? Icons.stop_rounded
                      : Icons.mic_none_rounded),
                  label: Text(_recording ? 'أوقف' : 'ابدأ التسميع'),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _reasonText(_error!),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                if (_recording && _heard.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      'سمعت: ${_heard.join(' ')}',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.hintColor),
                    ),
                  ),
                if (_result != null) ...[
                  const SizedBox(height: 12),
                  TasmiResultView(result: _result!),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class TasmiResultView extends StatelessWidget {
  const TasmiResultView({super.key, required this.result});

  final TasmiResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = theme.brightness == Brightness.dark
        ? const Color(0xFF2E7D32)
        : const Color(0xFFD7F0D8);
    final red = theme.colorScheme.error.withValues(alpha: 0.18);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'صحيح ${result.matched} من ${result.total}'
          '${result.missed > 0 ? ' · مفقود ${result.missed}' : ''}'
          '${result.wrong > 0 ? ' · مختلف ${result.wrong}' : ''}'
          '${result.extra > 0 ? ' · زائد ${result.extra}' : ''}',
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          textDirection: TextDirection.rtl,
          children: [
            for (final w in result.words)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: switch (w.status) {
                    TasmiStatus.matched => green,
                    TasmiStatus.wrong => red,
                    TasmiStatus.missed => null,
                  },
                  borderRadius: BorderRadius.circular(8),
                  border: w.status == TasmiStatus.missed
                      ? Border.all(color: theme.dividerColor)
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(w.expected, style: theme.textTheme.titleMedium),
                    if (w.status == TasmiStatus.wrong && w.heard != null)
                      Text(
                        'سُمِع: ${w.heard}',
                        style: theme.textTheme.labelSmall,
                      ),
                    if (w.status == TasmiStatus.missed)
                      Text('لم يُسمع', style: theme.textTheme.labelSmall),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'أخضر: سُمعت كما هي · بلا لون: لم تُسمع · أحمر: سُمعت كلمة أخرى. '
          'الحكم على التجويد ليس من عمل التطبيق.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
