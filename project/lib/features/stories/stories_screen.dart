// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_palettes.dart';
import '../quran/domain/mushaf_repository.dart';
import '../quran/domain/surah_meta.dart';
import '../quran/presentation/mushaf_reader_screen.dart';
import 'stories_data.dart';

/// Index of Quran stories. Tapping one opens the real Mushaf page where the
/// passage starts. The app writes no narrative of its own.
class StoriesScreen extends StatelessWidget {
  const StoriesScreen({super.key});

  Future<void> _open(BuildContext context, StoryRef story) async {
    try {
      final repo = await MushafRepository.load();
      final page = repo.pageOfAyah(story.surah, story.fromAyah);
      if (!context.mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MushafReaderScreen(initialPage: page)));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(appText(context, 'تعذر فتح المصحف.', 'Could not open the Mushaf.'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final arabic = AppStrings.of(context).isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(appText(context, 'قصص القرآن', 'Stories in the Quran'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            appText(
              context,
              'فهرس يدلّك على مواضع القصص في المصحف. اقرأ القصة من الآيات نفسها.',
              'An index to where each story appears in the Mushaf. Read it from the verses themselves.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          for (final story in storyIndex)
            Card(
              child: ListTile(
                title: Text(arabic ? story.titleAr : story.titleEn, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  arabic
                      ? 'سورة ${kSurahMeta[story.surah - 1].name}، الآيات ${story.fromAyah}-${story.toAyah}'
                      : 'Surah ${story.surah}, verses ${story.fromAyah}-${story.toAyah}',
                ),
                trailing: Icon(Icons.menu_book_rounded, color: pal.accent),
                onTap: () => _open(context, story),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            appText(context, 'الفهرس قيد المراجعة العلمية، وأرقام الآيات مطابقة لنص المصحف المرفق.', 'The index is pending scholarly review; verse numbers match the bundled Mushaf text.'),
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
