import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/mushaf_page_bundle.dart';

/// Fixed-page Madinah Mushaf reader. It deliberately fails closed when the
/// official, licensed 604-page bundle is not present.
class MushafPageReaderScreen extends StatefulWidget {
  const MushafPageReaderScreen({super.key, this.initialPage = 1});

  final int initialPage;

  @override
  State<MushafPageReaderScreen> createState() => _MushafPageReaderScreenState();
}

class _MushafPageReaderScreenState extends State<MushafPageReaderScreen> {
  late final Future<MushafPageBundle> _bundle = MushafPageBundle.load();
  late int _page = widget.initialPage.clamp(1, MushafPageBundle.expectedPageCount).toInt();
  late final PageController _controller =
      PageController(initialPage: _page - 1);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    if (page < 1 || page > MushafPageBundle.expectedPageCount) return;
    setState(() => _page = page);
    _controller.animateToPage(
      page - 1,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('مصحف المدينة'),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'الصفحة السابقة',
              onPressed: _page > 1 ? () => _goToPage(_page - 1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
            Center(child: Text('$_page / 604')),
            IconButton(
              tooltip: 'الصفحة التالية',
              onPressed: _page < 604 ? () => _goToPage(_page + 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
          ],
        ),
        body: FutureBuilder<MushafPageBundle>(
          future: _bundle,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _blocked(context, snapshot.error);
            }
            final bundle = snapshot.data!;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    '${bundle.publisher} · ${bundle.edition}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    reverse: true,
                    itemCount: bundle.pages.length,
                    onPageChanged: (index) => setState(() => _page = index + 1),
                    itemBuilder: (context, index) => _MushafPageImage(
                      key: ValueKey(bundle.pages[index].number),
                      bundle: bundle,
                      pageNumber: index + 1,
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Slider(
                    value: _page.toDouble(),
                    min: 1,
                    max: 604,
                    divisions: 603,
                    label: '$_page',
                    onChanged: (value) => _goToPage(value.round()),
                  ),
                ),
              ],
            );
          },
        ),
      );

  Widget _blocked(BuildContext context, Object? error) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.menu_book_outlined, size: 52),
              const SizedBox(height: 16),
              Text(
                'قارئ صفحات مصحف المدينة جاهز، لكن حزمة الصفحات الرسمية لم تُضف بعد.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              const Text(
                'لن نعرض صفحات تجريبية أو نخلط نصًا وخطًا وخريطة صفحات من طبعات مختلفة. يلزم ملف 604 صفحة من المصدر المحدد، مع إثبات إذن إعادة توزيعه ومراجعته.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                error is MushafBundleNotApprovedException
                    ? 'حالة الاعتماد: معلّق'
                    : 'تفاصيل التحقق: $error',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
}

class _MushafPageImage extends StatefulWidget {
  const _MushafPageImage({
    super.key,
    required this.bundle,
    required this.pageNumber,
  });

  final MushafPageBundle bundle;
  final int pageNumber;

  @override
  State<_MushafPageImage> createState() => _MushafPageImageState();
}

class _MushafPageImageState extends State<_MushafPageImage> {
  late Future<Uint8List> _pageBytes;

  @override
  void initState() {
    super.initState();
    _pageBytes = widget.bundle.loadVerifiedPage(widget.pageNumber);
  }

  @override
  void didUpdateWidget(covariant _MushafPageImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bundle != widget.bundle ||
        oldWidget.pageNumber != widget.pageNumber) {
      _pageBytes = widget.bundle.loadVerifiedPage(widget.pageNumber);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
        future: _pageBytes,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'تعذر التحقق من الصفحة ${widget.pageNumber}: ${snapshot.error}',
              ),
            );
          }
          return InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Center(
              child: AspectRatio(
                aspectRatio: 0.70,
                child: Image.memory(
                  snapshot.data!,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      const Center(child: Text('ملف الصفحة غير قابل للعرض.')),
                ),
              ),
            ),
          );
        },
      );
}
