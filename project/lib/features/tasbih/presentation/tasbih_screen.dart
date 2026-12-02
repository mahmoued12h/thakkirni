// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import '../../../core/localization/digits.dart';
import 'dart:async';

import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import '../../../core/theme/app_palettes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../domain/dhikr_phrase.dart';
import 'bead_string.dart';
import 'tasbih_controller.dart';
import '../domain/shake_detector.dart';

class TasbihScreen extends ConsumerStatefulWidget {
  const TasbihScreen({super.key, this.isActive = true});
  final bool isActive;
  @override
  ConsumerState<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends ConsumerState<TasbihScreen> with WidgetsBindingObserver {
  static const _uuid = Uuid();
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  final _shakeDetector = ShakeDetector();
  bool _appResumed = true;
  bool _shakeEnabled = true;
  bool _hapticsEnabled = true;
  bool _beadsMode = true;
  String _layout = 'window'; // window | ring | arc
  bool _amber = true;
  static const _layoutPreferenceKey = 'tasbih_layout';
  static const _amberPreferenceKey = 'tasbih_amber';
  static const _beadsPreferenceKey = 'tasbih_beads_mode';
  // Streams are created once. Creating them inside build() resubscribed both
  // StreamBuilders on every tap or shake.
  late final Stream<List<TasbihLog>> _logsStream;
  late final Stream<List<CustomDhikrPhrase>> _customPhrasesStream;

  static const _shakePreferenceKey = 'tasbih_shake_enabled';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final database = ref.read(appDatabaseProvider);
    _logsStream = database.watchTodayLogs();
    _customPhrasesStream = database.select(database.customDhikrPhrases).watch();
    _loadShakePreference();
    _syncShakeListener();
  }

  @override
  void didUpdateWidget(covariant TasbihScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) _syncShakeListener();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _syncShakeListener();
  }

  Future<void> _loadShakePreference() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _shakeEnabled = preferences.getBool(_shakePreferenceKey) ?? true;
      _hapticsEnabled = preferences.getBool(TasbihController.hapticsPreferenceKey) ?? true;
      _beadsMode = preferences.getBool(_beadsPreferenceKey) ?? true;
      _layout = preferences.getString(_layoutPreferenceKey) ?? 'window';
      _amber = preferences.getBool(_amberPreferenceKey) ?? true;
    });
    _syncShakeListener();
  }

  Future<void> _setShakeEnabled(bool enabled) async {
    setState(() => _shakeEnabled = enabled);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_shakePreferenceKey, enabled);
    _syncShakeListener();
  }

  Future<void> _cycleLayout() async {
    final next = _layout == 'window' ? 'ring' : (_layout == 'ring' ? 'arc' : 'window');
    setState(() => _layout = next);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_layoutPreferenceKey, next);
  }

  Future<void> _toggleAmber() async {
    setState(() => _amber = !_amber);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_amberPreferenceKey, _amber);
  }

  Future<void> _setBeadsMode(bool beads) async {
    setState(() => _beadsMode = beads);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_beadsPreferenceKey, beads);
  }

  Future<void> _setHapticsEnabled(bool enabled) async {
    setState(() => _hapticsEnabled = enabled);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(TasbihController.hapticsPreferenceKey, enabled);
  }

  void _syncShakeListener() {
    final shouldListen = widget.isActive && _appResumed && _shakeEnabled;
    if (!shouldListen) {
      _accelerometerSubscription?.cancel();
      _accelerometerSubscription = null;
      return;
    }
    if (_accelerometerSubscription != null) return;
    _accelerometerSubscription = accelerometerEventStream().listen(
      _onAccelerometer,
      onError: (Object _) {
        _accelerometerSubscription?.cancel();
        _accelerometerSubscription = null;
      },
      cancelOnError: true,
    );
  }

  void _onAccelerometer(AccelerometerEvent event) {
    if (!_shakeDetector.shouldCount(
      x: event.x,
      y: event.y,
      z: event.z,
      at: DateTime.now(),
    )) return;
    ref.read(tasbihControllerProvider.notifier).increment();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _accelerometerSubscription?.cancel();
    super.dispose();
  }

  Future<void> _addPhrase() async {
    final textController = TextEditingController();
    var target = 33;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('إضافة ذكر جديد'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: textController,
                autofocus: true,
                textDirection: TextDirection.rtl,
                maxLength: 180,
                decoration: const InputDecoration(labelText: 'نص الذكر', hintText: 'اكتب الذكر كما تريد'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                value: target,
                decoration: const InputDecoration(labelText: 'هدف الحلقة'),
                items: const [33, 99, 100, 1000]
                    .map((v) => DropdownMenuItem(value: v, child: Text('$v مرة')))
                    .toList(),
                onChanged: (v) => setDialogState(() => target = v ?? 33),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    final phraseText = textController.text.trim();
    textController.dispose();
    if (result != true || phraseText.isEmpty) return;
    final id = 'custom_${_uuid.v4()}';
    await ref.read(appDatabaseProvider).into(ref.read(appDatabaseProvider).customDhikrPhrases).insert(
      CustomDhikrPhrasesCompanion.insert(
        phraseId: id, phraseText: phraseText, target: drift.Value(target), createdAt: DateTime.now(),
      ),
    );
    await ref.read(tasbihControllerProvider.notifier).selectPhrase(
      DhikrPhrase(id: id, text: phraseText, target: target),
    );
  }

  Future<void> _deletePhrase(CustomDhikrPhrase phrase) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الذكر؟'),
        content: Text('سيُحذف "${phrase.phraseText}" من قائمة الأذكار المخصصة. سيظل سجله السابق محفوظًا.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
        ],
      ),
    );
    if (confirm == true) {
      await (ref.read(appDatabaseProvider).delete(ref.read(appDatabaseProvider).customDhikrPhrases)
        ..where((t) => t.phraseId.equals(phrase.phraseId))).go();
      final state = ref.read(tasbihControllerProvider);
      if (state.phrase.id == phrase.phraseId) {
        await ref.read(tasbihControllerProvider.notifier).selectPhrase(defaultDhikrPhrases.first);
      }
    }
  }

  String _localizedNumber(BuildContext context, int value) {
    return localizeDigits(value.toString(), arabicLocale: Localizations.localeOf(context).languageCode == 'ar');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tasbihControllerProvider);
    final controller = ref.read(tasbihControllerProvider.notifier);
    final logs = _logsStream;
    final customPhrases = _customPhrasesStream;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(appText(context, 'السبحة والسجل', 'Tasbih & log'), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text(appText(context, 'كل تسبيحة تُحفظ في سجلّك اليومي على جهازك. يمكنك العد باللمس أو هز الهاتف.', 'Every remembrance is saved to your daily log. Tap or shake your phone to count.'), style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 16),
        Card(
          color: context.pal.heroB,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(appText(context, 'الذكر الحالي', 'Current dhikr'), style: TextStyle(color: context.pal.onHeroMuted)),
                const SizedBox(height: 8),
                DropdownButton<DhikrPhrase>(
                  value: [...defaultDhikrPhrases, if (!defaultDhikrPhrases.any((p) => p.id == state.phrase.id)) state.phrase]
                      .firstWhere((p) => p.id == state.phrase.id),
                  dropdownColor: context.pal.heroB,
                  underline: const SizedBox.shrink(),
                  style:  TextStyle(color: context.pal.onHero, fontSize: 16),
                  items: [
                    ...defaultDhikrPhrases.map((p) => DropdownMenuItem(value: p, child: Text(p.text))),
                    if (!defaultDhikrPhrases.any((p) => p.id == state.phrase.id))
                      DropdownMenuItem(value: state.phrase, child: Text(state.phrase.text)),
                  ],
                  onChanged: (phrase) { if (phrase != null) controller.selectPhrase(phrase); },
                ),
                const SizedBox(height: 8),
                StreamBuilder<List<CustomDhikrPhrase>>(
                  stream: customPhrases,
                  builder: (context, snapshot) {
                    final custom = snapshot.data ?? [];
                    return Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      children: [
                        TextButton.icon(
                          onPressed: _addPhrase,
                          icon:  Icon(Icons.add_circle_outline, color: context.pal.onHero),
                          label: Text(appText(context, 'إضافة ذكر', 'Add dhikr'), style: TextStyle(color: context.pal.onHero)),
                        ),
                        ...custom.map((p) => InputChip(
                          label: Text(p.phraseText, overflow: TextOverflow.ellipsis),
                          onPressed: () => controller.selectPhrase(DhikrPhrase(id: p.phraseId, text: p.phraseText, target: p.target)),
                          onDeleted: () => _deletePhrase(p),
                        )),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.pal.onHero.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _shakeEnabled,
                    onChanged: _setShakeEnabled,
                    activeColor: context.pal.onHero,
                    title: Text(
                      appText(context, 'العد بهز الهاتف', 'Count by shaking'),
                      style:  TextStyle(color: context.pal.onHero, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      appText(context, 'يمكنك إيقافه والعد باللمس فقط', 'Turn this off to use tap counting only'),
                      style:  TextStyle(color: context.pal.onHeroMuted, fontSize: 12),
                    ),
                    secondary:  Icon(Icons.vibration_rounded, color: context.pal.onHero),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.pal.onHero.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _hapticsEnabled,
                    onChanged: _setHapticsEnabled,
                    activeColor: context.pal.onHero,
                    title: Text(
                      appText(context, 'الاهتزاز عند التسبيح', 'Vibrate on count'),
                      style:  TextStyle(color: context.pal.onHero, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      appText(context, 'اهتزاز خفيف مع كل تسبيحة', 'A light buzz on every count'),
                      style:  TextStyle(color: context.pal.onHeroMuted, fontSize: 12),
                    ),
                    secondary:  Icon(Icons.vibration_rounded, color: context.pal.onHero),
                  ),
                ),
                const SizedBox(height: 12),
                if (_beadsMode) ...[
                  Text(_localizedNumber(context, state.count), style: TextStyle(color: context.pal.onHero, fontSize: 54, fontWeight: FontWeight.bold, height: 1.2)),
                  BeadString(
                    roundDone: state.milestone > 0,
                    ring: _layout == 'ring',
                    window: _layout == 'window',
                    amber: _amber,
                    onBead: () => controller.increment(fromBead: true),
                    center: _layout == 'ring'
                        ? Text(_localizedNumber(context, state.count), style: TextStyle(color: context.pal.onHero, fontSize: 54, fontWeight: FontWeight.bold))
                        : null,
                  ),
                  Text(appText(context, 'حرّك الخرزة وستدفع التي بعدها', 'Move a bead and it pushes the next'), style: TextStyle(color: context.pal.onHeroMuted)),
                  Wrap(alignment: WrapAlignment.center, spacing: 4, children: [
                    TextButton(
                      onPressed: _cycleLayout,
                      child: Text(appText(context, 'الشكل: ${_layout == 'window' ? 'خمس خرزات' : (_layout == 'ring' ? 'حلقة' : 'قوس')}', 'Layout: ${_layout == 'window' ? 'five beads' : (_layout == 'ring' ? 'ring' : 'arc')}'), style: TextStyle(color: context.pal.onHero)),
                    ),
                    TextButton(
                      onPressed: _toggleAmber,
                      child: Text(_amber ? appText(context, 'خرز: عنبر', 'Beads: amber') : appText(context, 'خرز: بلون الثيم', 'Beads: theme'), style: TextStyle(color: context.pal.onHero)),
                    ),
                  ]),
                ] else ...[
                GestureDetector(
                  onTap: controller.increment,
                  child: AnimatedScale(
                    scale: state.milestone > 0 ? 1.035 : 1,
                    duration: const Duration(milliseconds: 180),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 184,
                      height: 184,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.pal.heroB,
                        border: Border.all(color: context.pal.onHero, width: 4),
                        boxShadow: [BoxShadow(color: context.pal.onHero.withValues(alpha: .18), blurRadius: 24)],
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_localizedNumber(context, state.count), style:  TextStyle(color: context.pal.onHero, fontSize: 54, fontWeight: FontWeight.bold)),
                            Text(appText(context, 'اضغط للتسبيح', 'Tap to count'), style: TextStyle(color: context.pal.onHero)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                ],
                TextButton(
                  onPressed: () => _setBeadsMode(!_beadsMode),
                  child: Text(_beadsMode ? appText(context, 'وضع اللمس', 'Tap mode') : appText(context, 'وضع الخرز', 'Bead mode'), style: TextStyle(color: context.pal.onHero)),
                ),
                const SizedBox(height: 14),
                Text(
                  state.count >= state.phrase.target
                      ? appText(context, 'اكتملت اللفة ${_localizedNumber(context, state.laps)}', 'Lap ${_localizedNumber(context, state.laps)} complete')
                      : appText(context, 'لفة ${_localizedNumber(context, state.laps + 1)}', 'Lap ${_localizedNumber(context, state.laps + 1)}'),
                  style: TextStyle(color: context.pal.onHero, fontWeight: FontWeight.w700),
                ),
                Text(appText(context, 'المجموع اليوم: ${_localizedNumber(context, state.total)}', 'Total today: ${_localizedNumber(context, state.total)}'), style: TextStyle(color: context.pal.onHero, fontWeight: FontWeight.w700)),
                Text(appText(context, 'الهدف: ${_localizedNumber(context, state.phrase.target)}', 'Target: ${_localizedNumber(context, state.phrase.target)}'), style:  TextStyle(color: context.pal.onHero)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: (state.count / state.phrase.target).clamp(0.0, 1.0),
                    minHeight: 8,
                    color: context.pal.onHero,
                    backgroundColor: context.pal.onHeroFaint,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  state.count >= state.phrase.target ? appText(context, 'اكتملت الحلقة، تقبّل الله ذكرك 🌿 المسّة التالية تبدأ لفة جديدة', 'Round completed. May Allah accept your remembrance 🌿 The next count starts a new lap') : appText(context, 'المتبقي ${_localizedNumber(context, (state.phrase.target - state.count).clamp(0, state.phrase.target))}', 'Remaining: ${_localizedNumber(context, (state.phrase.target - state.count).clamp(0, state.phrase.target))}'),
                  style:  TextStyle(color: context.pal.onHero),
                ),
                OutlinedButton.icon(
                  onPressed: controller.reset,
                  icon: const Icon(Icons.refresh),
                  label: Text(appText(context, 'بدء حلقة جديدة', 'Start a new round')),
                  style: OutlinedButton.styleFrom(foregroundColor: context.pal.onHero, side:  BorderSide(color: context.pal.onHero.withValues(alpha: .6))),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(appText(context, 'سجل تسبيحاتي اليوم', 'My remembrance log today'), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        StreamBuilder<List<TasbihLog>>(
          stream: logs,
          builder: (context, snapshot) {
            final rows = snapshot.data ?? [];
            final total = rows.fold<int>(0, (sum, row) => sum + row.count);
            if (rows.isEmpty) {
              return const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('ابدأ التسبيح وسيظهر سجلك هنا بإذن الله.')));
            }
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(appText(context, 'إجمالي تسبيحات اليوم', 'Total remembrances today'), style: Theme.of(context).textTheme.titleMedium)),
                        Text(_localizedNumber(context, total), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: context.pal.heroB)),
                      ],
                    ),
                    const Divider(height: 20),
                    ...rows.map((row) {
                      final ratio = (row.count / 100).clamp(0.0, 1.0);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              Expanded(child: Text(row.phraseText)),
                              Text(_localizedNumber(context, row.count), style: const TextStyle(fontWeight: FontWeight.bold)),
                            ]),
                            const SizedBox(height: 6),
                            LinearProgressIndicator(value: ratio, minHeight: 5, borderRadius: BorderRadius.circular(8)),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
