import 'package:flutter/material.dart';
import '../../../core/localization/app_strings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:drift/drift.dart' as drift;

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../data/athkar_content_seed.dart';

class AthkarScreen extends ConsumerStatefulWidget {
  const AthkarScreen({super.key});

  @override
  ConsumerState<AthkarScreen> createState() => _AthkarScreenState();
}

class _AthkarScreenState extends ConsumerState<AthkarScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  bool _seedStarted = false;

  static const _tabLabels = ['أذكار الصباح', 'أذكار المساء', 'الأدعية', 'الأحاديث', 'سنن وآداب نبوية', 'فضل الذكر'];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: _tabLabels.length, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_seedStarted) {
      _seedStarted = true;
      Future.microtask(() async {
        try {
          await AthkarContentSeed.install(ref.read(appDatabaseProvider));
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('تعذر تجهيز المحتوى المحلي. حاول مرة أخرى.')),
            );
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  String _dateKey() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _decrement(AthkarCatalogData item) async {
    final db = ref.read(appDatabaseProvider);
    final date = _dateKey();
    final existing = await (db.select(db.athkarProgress)
          ..where((row) => row.itemId.equals(item.itemId) & row.dateKey.equals(date)))
        .getSingleOrNull();
    final current = existing?.remaining ?? item.repeatCount;
    if (current <= 0) return;
    final next = current - 1;
    final now = DateTime.now();
    if (existing == null) {
      await db.into(db.athkarProgress).insert(AthkarProgressCompanion.insert(
        itemId: item.itemId,
        category: item.category,
        remaining: next,
        dateKey: date,
        updatedAt: now,
      ));
    } else {
      await (db.update(db.athkarProgress)..where((row) => row.id.equals(existing.id)))
          .write(AthkarProgressCompanion(
        remaining: drift.Value(next),
        updatedAt: drift.Value(now),
      ));
    }
    await HapticFeedback.lightImpact();
    if (next == 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أحسنت، اكتمل الذكر بفضل الله 🌿')),
      );
      await HapticFeedback.mediumImpact();
    }
  }

  Stream<int?> _remainingStream(String itemId) {
    final db = ref.read(appDatabaseProvider);
    return (db.select(db.athkarProgress)
          ..where((row) => row.itemId.equals(itemId) & row.dateKey.equals(_dateKey())))
        .watchSingleOrNull()
        .map((row) => row?.remaining);
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(appText(context, 'الأذكار والأدعية', 'Athkar & duas')),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: _tabLabels.map((label) => Tab(text: label)).toList(),
        ),
      ),
      body: Column(
        children: [
          _buildIntegrityNotice(context),
          Expanded(
            child: StreamBuilder<List<AthkarCatalogData>>(
              stream: (db.select(db.athkarCatalog)
                  ..where((row) => row.verificationStatus.equals('approved'))).watch(),
              builder: (context, athkarSnapshot) {
                return StreamBuilder<List<HadithCatalogData>>(
                  stream: (db.select(db.hadithCatalog)
                      ..where((row) => row.verificationStatus.equals('approved'))).watch(),
                  builder: (context, hadithSnapshot) {
                    if (athkarSnapshot.hasError || hadithSnapshot.hasError) {
                      return const Center(child: Text('تعذر تحميل المحتوى المحلي.'));
                    }
                    if (!athkarSnapshot.hasData || !hadithSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final items = athkarSnapshot.data!;
                    final hadiths = hadithSnapshot.data!;
                    return TabBarView(
                      controller: _tabs,
                      children: [
                        _buildAthkarList(items.where((e) => e.category == 'morning').toList()),
                        _buildAthkarList(items.where((e) => e.category == 'evening').toList()),
                        _buildEmptyCategory('الأدعية الجامعة ستُتاح بعد مطابقة ألفاظها ومصادرها واعتمادها للمراجعة والنشر.'),
                        _buildHadithList(hadiths),
                        _buildEditorialLibraryState(
                          icon: Icons.volunteer_activism_outlined,
                          title: 'سنن وآداب نبوية',
                          message: 'سيضم هذا القسم أعمالًا وآدابًا ثابتة بالدليل، مع بيان وقت العمل وشرح مختصر والتخريج ودرجة الحديث. لن نَصِف سنة بأنها مهجورة دون دليل.',
                        ),
                        _buildEditorialLibraryState(
                          icon: Icons.auto_awesome_outlined,
                          title: 'أذكار عظيمة الفضل',
                          message: 'سيعرض هذا القسم فضائل الأذكار التي ثبت دليلها، مع سياق الفضل والعدد أو الوقت عند ثبوتهما فقط. لن نضع ترتيبًا عامًا أو فضلًا غير موثق.',
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntegrityNotice(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondary.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).colorScheme.secondary.withValues(alpha: .45)),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.verified_outlined, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'لا يُعرض أي نص ديني قبل التحقق من لفظه ومصدره ومراجعته واعتماده. المحتوى غير المعتمد غير متاح داخل التطبيق.',
                style: TextStyle(fontSize: 12, height: 1.5),
              ),
            ),
          ],
        ),
      );

  Widget _buildAthkarList(List<AthkarCatalogData> items) {
    if (items.isEmpty) return _buildEmptyCategory('لا توجد أذكار معتمدة في هذا القسم حتى الآن.');
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        return StreamBuilder<int?>(
          stream: _remainingStream(item.itemId),
          builder: (context, snapshot) {
            final remaining = snapshot.data ?? item.repeatCount;
            final completed = remaining == 0;
            final done = item.repeatCount - remaining;
            final progress = item.repeatCount == 0 ? 0.0 : done / item.repeatCount;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(item.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
                        _approvedBadge(),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SelectableText(
                      item.arabicText,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(height: 2.0),
                    ),
                    if (item.virtue != null) ...[
                      const SizedBox(height: 10),
                      Text(item.virtue!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                    ],
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: progress, minHeight: 6, borderRadius: BorderRadius.circular(8)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: Text(completed ? 'اكتمل الذكر بفضل الله' : 'المتبقي: $remaining من ${item.repeatCount}')),
                        IconButton(
                          tooltip: appText(context, 'مشاركة الذكر', 'Share dhikr'),
                          onPressed: () => Share.share('${item.arabicText}\n${item.sourceReference}'),
                          icon: const Icon(Icons.share_outlined),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: completed ? null : () => _decrement(item),
                          icon: Icon(completed ? Icons.check_circle : Icons.touch_app),
                          label: Text(completed ? 'تم' : 'تسبيح'),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Text('المصدر: ${item.sourceReference}', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHadithList(List<HadithCatalogData> hadiths) {
    if (hadiths.isEmpty) return _buildEmptyCategory('ستظهر الأحاديث بعد إدخال النصوص ومراجعة تخريجها.');
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: hadiths.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final hadith = hadiths[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [Expanded(child: Text(hadith.topic, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))), _reviewBadge()]),
                const SizedBox(height: 12),
                SelectableText(hadith.arabicText, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(height: 1.9)),
                const SizedBox(height: 12),
                Text('الراوي: ${hadith.narrator}'),
                const SizedBox(height: 4),
                Text('التخريج: ${hadith.collectionReference}'),
                const SizedBox(height: 4),
                Text('الدرجة المنقولة: ${hadith.grade}'),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: IconButton(
                    tooltip: appText(context, 'مشاركة الحديث', 'Share hadith'),
                    onPressed: () => Share.share('${hadith.arabicText}\n${hadith.narrator}\n${hadith.collectionReference}\n${hadith.grade}'),
                    icon: const Icon(Icons.share_outlined),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _approvedBadge() => const Chip(
        avatar: Icon(Icons.verified_outlined, size: 15),
        label: Text('معتمد للنشر', style: TextStyle(fontSize: 10)),
        visualDensity: VisualDensity.compact,
      );

  Widget _buildEditorialLibraryState({
    required IconData icon,
    required String title,
    required String message,
  }) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48),
              const SizedBox(height: 14),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.7)),
              const SizedBox(height: 14),
              const Chip(
                avatar: Icon(Icons.fact_check_outlined, size: 16),
                label: Text('المحتوى قيد الجمع والمراجعة'),
              ),
            ],
          ),
        ),
      );

  Widget _buildEmptyCategory(String message) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.menu_book_outlined, size: 44),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
            ],
          ),
        ),
      );
}
