import 'dart:math' as math;
import 'dart:async';

import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/theme/thakkirni_theme.dart';
import '../../../core/localization/app_strings.dart';
import '../domain/dhikr_phrase.dart';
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

  static const _shakePreferenceKey = 'tasbih_shake_enabled';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    setState(() => _shakeEnabled = preferences.getBool(_shakePreferenceKey) ?? true);
    _syncShakeListener();
  }

  Future<void> _setShakeEnabled(bool enabled) async {
    setState(() => _shakeEnabled = enabled);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_shakePreferenceKey, enabled);
    _syncShakeListener();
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
    final digits = Localizations.localeOf(context).languageCode == 'ar'
        ? '٠١٢٣٤٥٦٧٨٩'
        : '0123456789';
    return value.toString().split('').map((c) =>
        int.tryParse(c) == null ? c : digits[int.parse(c)]).join();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tasbihControllerProvider);
    final controller = ref.read(tasbihControllerProvider.notifier);
    final db = ref.watch(appDatabaseProvider);
    final logs = db.watchTodayLogs();
    final customPhrases = db.select(db.customDhikrPhrases).watch();

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(appText(context, 'السبحة والسجل', 'Tasbih & log'), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text(appText(context, 'كل تسبيحة تُحفظ في سجلّك اليومي على جهازك. يمكنك العد باللمس أو هز الهاتف.', 'Every remembrance is saved to your daily log. Tap or shake your phone to count.'), style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 16),
        Card(
          color: AppColors.emerald,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(appText(context, 'الذكر الحالي', 'Current dhikr'), style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                DropdownButton<DhikrPhrase>(
                  value: [...defaultDhikrPhrases, if (!defaultDhikrPhrases.any((p) => p.id == state.phrase.id)) state.phrase]
                      .firstWhere((p) => p.id == state.phrase.id),
                  dropdownColor: AppColors.darkCard,
                  underline: const SizedBox.shrink(),
                  style: const TextStyle(color: Colors.white, fontSize: 16),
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
                          icon: const Icon(Icons.add_circle_outline, color: AppColors.softGold),
                          label: Text(appText(context, 'إضافة ذكر', 'Add dhikr'), style: TextStyle(color: AppColors.softGold)),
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
                    color: Colors.white.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _shakeEnabled,
                    onChanged: _setShakeEnabled,
                    activeColor: AppColors.softGold,
                    title: Text(
                      appText(context, 'العد بهز الهاتف', 'Count by shaking'),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      appText(context, 'يمكنك إيقافه والعد باللمس فقط', 'Turn this off to use tap counting only'),
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    secondary: const Icon(Icons.vibration_rounded, color: AppColors.softGold),
                  ),
                ),
                const SizedBox(height: 12),
                InteractiveTasbihBeads(count: state.count, target: state.phrase.target, countLabel: _localizedNumber(context, state.count), onCount: controller.increment),
                const SizedBox(height: 14),
                Text(appText(context, 'الهدف: ${_localizedNumber(context, state.phrase.target)}', 'Target: ${_localizedNumber(context, state.phrase.target)}'), style: const TextStyle(color: Colors.white)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: (state.count / state.phrase.target).clamp(0.0, 1.0),
                    minHeight: 8,
                    color: AppColors.softGold,
                    backgroundColor: Colors.white24,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  state.count >= state.phrase.target ? appText(context, 'اكتملت الحلقة، تقبّل الله ذكرك 🌿', 'Round completed. May Allah accept your remembrance 🌿') : appText(context, 'المتبقي ${_localizedNumber(context, (state.phrase.target - state.count).clamp(0, state.phrase.target))}', 'Remaining: ${_localizedNumber(context, (state.phrase.target - state.count).clamp(0, state.phrase.target))}'),
                  style: const TextStyle(color: Colors.white),
                ),
                OutlinedButton.icon(
                  onPressed: controller.reset,
                  icon: const Icon(Icons.refresh),
                  label: Text(appText(context, 'بدء حلقة جديدة', 'Start a new round')),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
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
                        Text(_localizedNumber(context, total), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.emerald)),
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

class _TasbihBeadsPainter extends CustomPainter {
  const _TasbihBeadsPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final beadPaint = Paint()..color = AppColors.softGold;
    final activePaint = Paint()..color = Colors.white;
    final linePaint = Paint()
      ..color = AppColors.softGold.withValues(alpha: .65)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final rect = Rect.fromLTWH(8, 2, size.width - 16, size.height * 1.8);
    canvas.drawArc(rect, 3.35, 2.72, false, linePaint);
    const count = 27;
    final activeIndex = ((progress.clamp(0.0, 1.0)) * count).floor().clamp(0, count - 1);
    for (var i = 0; i < count; i++) {
      final angle = 3.35 + (2.72 * i / (count - 1));
      final x = size.width / 2 + (size.width * .46) * math.cos(angle);
      final y = size.height * .82 + (size.height * .78) * math.sin(angle);
      canvas.drawCircle(Offset(x, y), i == activeIndex ? 5.5 : 4, i == activeIndex ? activePaint : beadPaint);
    }
  }


  @override
  bool shouldRepaint(covariant _TasbihBeadsPainter oldDelegate) => oldDelegate.progress != progress;
}

class InteractiveTasbihBeads extends StatefulWidget {
  const InteractiveTasbihBeads({super.key, required this.count, required this.target, required this.countLabel, required this.onCount});
  final int count, target;
  final String countLabel;
  final VoidCallback onCount;
  @override
  State<InteractiveTasbihBeads> createState() => _InteractiveTasbihBeadsState();
}

class _InteractiveTasbihBeadsState extends State<InteractiveTasbihBeads> {
  static const int beadCount = 33;
  int? lastBead;

  int beadAt(Offset p, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final dx = (p.dx - center.dx) / (size.width * .405);
    final dy = (p.dy - center.dy) / (size.height * .365);
    final angle = math.atan2(dy, dx) + math.pi / 2 - widget.count * 2 * math.pi / beadCount;
    final normalized = (angle % (2 * math.pi) + 2 * math.pi) % (2 * math.pi);
    return ((normalized / (2 * math.pi) * beadCount).round()) % beadCount;
  }

  void move(Offset p, Size size) {
    final next = beadAt(p, size), previous = lastBead;
    lastBead = next;
    if (previous == null || previous == next) return;
    final forward = (next - previous + beadCount) % beadCount;
    if (forward == 0 || forward > beadCount ~/ 2) return;
    for (var i = 0; i < forward.clamp(0, 6).toInt(); i++) {
      widget.onCount();
    }
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      label: 'سبحة تفاعلية، \${widget.countLabel} من \${widget.target}',
      hint: 'اسحب إصبعك على الخرز لتحريك السبحة والعد',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onCount,
        onPanStart: (d) {
          final box = context.findRenderObject() as RenderBox?;
          if (box != null) lastBead = beadAt(d.localPosition, box.size);
        },
        onPanUpdate: (d) {
          final box = context.findRenderObject() as RenderBox?;
          if (box != null) move(d.localPosition, box.size);
        },
        onPanEnd: (_) => lastBead = null,
        onPanCancel: () => lastBead = null,
        child: SizedBox(
          width: 320, height: 300,
          child: Stack(alignment: Alignment.center, children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: (widget.count - 1).toDouble(), end: widget.count.toDouble()),
              duration: const Duration(milliseconds: 170),
              curve: Curves.easeOutCubic,
              builder: (context, animatedCount, child) => CustomPaint(
                size: const Size(320, 300),
                painter: _RealBeadLoopPainter(
                  activeBead: widget.count % beadCount,
                  rotation: animatedCount * 2 * math.pi / beadCount,
                ),
              ),
            ),
            Container(
              width: 150, height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(center: Alignment(-.28, -.35), colors: [Color(0xFF236B58), Color(0xFF0A3028), Color(0xFF061E19)]),
                border: Border.all(color: const Color(0xFFE5C158), width: 2.2),
                boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 20, offset: Offset(0, 9)), BoxShadow(color: Color(0x55E5C158), blurRadius: 18, spreadRadius: 1)],
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(widget.countLabel, style: const TextStyle(color: Color(0xFFFFE7A0), fontSize: 48, fontWeight: FontWeight.w800, height: 1.1)),
                const SizedBox(height: 5),
                const Text('اسحب الخرزة التالية', style: TextStyle(color: Color(0xFFE8DDBB), fontSize: 12)),
                const SizedBox(height: 3),
                Text('من \${widget.target}', style: const TextStyle(color: Color(0xFFC7A84B), fontSize: 11)),
              ]),
            ),
          ]),
        ),
      ),
    ),
  );
}

class _RealBeadLoopPainter extends CustomPainter {
  const _RealBeadLoopPainter({required this.activeBead, required this.rotation});
  final int activeBead;
  final double rotation;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final points = List<Offset>.generate(33, (i) {
      final a = -math.pi / 2 + 2 * math.pi * i / 33 + rotation;
      return Offset(center.dx + math.cos(a) * size.width * .405, center.dy + math.sin(a) * size.height * .365);
    });
    final cord = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) { cord.lineTo(p.dx, p.dy); }
    cord.close();
    canvas.drawShadow(cord, const Color(0x99000000), 7, true);
    canvas.drawPath(cord, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = const Color(0xFFB58A36));
    canvas.drawPath(cord, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = const Color(0xFFFFE6A0));
    for (var i = 0; i < points.length; i++) {
      final p = points[i], radius = i == activeBead ? 10.2 : 8.2;
      final rect = Rect.fromCircle(center: p, radius: radius);
      canvas.drawCircle(p.translate(1.3, 2.8), radius + .8, Paint()..color = const Color(0x88000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      canvas.drawCircle(p, radius, Paint()..shader = const RadialGradient(
        center: Alignment(-.35, -.42), radius: .95,
        colors: [Color(0xFFB4D5A7), Color(0xFF3E8B69), Color(0xFF12513F), Color(0xFF06271F)],
        stops: [0, .22, .68, 1],
      ).createShader(rect));
      canvas.drawCircle(p.translate(-radius * .28, -radius * .34), radius * .22, Paint()..color = const Color(0xBFFFFFFF));
      if (i == activeBead) canvas.drawCircle(p, radius + 3, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = const Color(0xFFFFE39A));
    }
    final imam = points.first;
    canvas.drawCircle(imam, 12, Paint()..color = const Color(0xFFD4AF37));
    canvas.drawCircle(imam, 8, Paint()..color = const Color(0xFF174B3B));
    final tassel = Path()..moveTo(imam.dx, imam.dy - 12)..quadraticBezierTo(imam.dx + 1, imam.dy - 25, imam.dx + 9, imam.dy - 30);
    canvas.drawPath(tassel, Paint()..color = const Color(0xFFD4AF37)..style = PaintingStyle.stroke..strokeWidth = 2..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _RealBeadLoopPainter old) => old.activeBead != activeBead || old.rotation != rotation;
}
