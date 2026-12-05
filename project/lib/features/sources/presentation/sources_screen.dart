// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// One place for sources, licences and review status. Review flags are NOT
/// removed, only moved here: nothing in the app is scholarly reviewed yet unless
/// this page says so.
class SourceItem {
  const SourceItem(this.title, this.what, this.source, this.licence, this.status, {this.url});
  final String title;
  final String what;
  final String source;
  final String licence;
  final String status;
  final String? url;
}

const _sourceItems = <SourceItem>[
  SourceItem(
    'نطق وترجمة أدعية حصن المسلم',
    'النقل الحرفي اللاتيني والترجمة الإنجليزية الظاهران في رف الأدعية.',
    'مجموعة OpenDua الإصدار 0.0.4 (Ihsan Labs / Human Development Fund) وهي مبنية على حصن المسلم للقحطاني.',
    'CC BY 4.0 للنص التحريري والبنية. المجموعة لا تدّعي ملكية النصوص الدينية الأصلية، ونصوصها العربية تبقى على أساس «منسوبة لمصدرها وقابلة للإزالة عند الاعتراض».',
    'لم تتم مراجعة علمية. الحالة: قيد المراجعة.',
    url: 'https://opendua.org',
  ),
  SourceItem(
    'نص القرآن الكريم',
    'نص المصحف (الرسم العثماني) المستخدم في البحث والقراءة والأدوات.',
    'مشروع تنزيل (Tanzil) الإصدار 1.1، tanzil.net',
    'Creative Commons Attribution 3.0، النص يُنسخ كما هو دون تغيير.',
    'مطابقة تقنية لملفات Tanzil، وليست شهادة من جهة علمية. المراجعة العلمية لم تتم.',
    url: 'https://tanzil.net/docs/Text_License',
  ),
  SourceItem(
    'المصحف الشريف (صفحات وخط حفص)',
    'ترقيم الصفحات والأسطر وخط حفص في قارئ الصفحات.',
    'مجمع الملك فهد لطباعة المصحف الشريف (نسخة KFGQPC Hafs v2.0)، وصلت من مرآة غير رسمية.',
    'خط المجمع بترخيصه الخاص: لا يُعدَّل ولا يُجزَّأ ولا يُستخدم خارج المصحف.',
    'مؤقت: لم تُقارَن الملفات مع الموقع الرسمي، ولا مراجعة تحريرية. تبقى حالة المراجعة "معلّقة".',
  ),
  SourceItem(
    'مكتبة صحيح البخاري ومسلم (اختيارية)',
    'نص الكتابين يُحمَّل عند الطلب ويُحفظ على الجهاز للبحث دون إنترنت.',
    'fawazahmed0/hadith-api (النسخة 1) على GitHub، مع بصمة SHA-256 مثبّتة للتحقق من الملف.',
    'Unlicense (مشاع). مصدر النص الأصلي داخل المجموعة لم يُتحقَّق منه بشكل مستقل.',
    'لم تتم مراجعة علمية. لا توجد درجات في المصدر ولا يضيف التطبيق درجات من عنده.',
    url: 'https://github.com/fawazahmed0/hadith-api',
  ),
  SourceItem(
    'الأذكار والأحاديث المختارة والسنن',
    'المحتوى الذي يظهر في الأذكار والمختارات وفي الودجت وبطاقة الحال.',
    'دفعات محتوى داخل التطبيق، لكل عنصر مرجعه. لا يضيف التطبيق نصًا من عنده.',
    'نصوص دينية متداولة؛ كل دفعة وثّقنا مصدرها في ملفات المراجعة بالمستودع.',
    'قيد المراجعة: ما لم تُوقّع جهة مؤهلة باسمها تبقى كل العناصر "معلّقة".',
  ),
  SourceItem(
    'مواقيت الصلاة',
    'الحساب يتم على الجهاز بالكامل من إحداثيات المكان وتاريخه.',
    'مكتبة adhan_dart وزوايا الطرق المنشورة. اختبرنا النتائج مع Aladhan وحاسب فلكي (NOAA/Meeus) في 28 مدينة.',
    'MIT للمكتبة. الاختبارات تحفظ مرجعًا واحدًا من Aladhan للمقارنة فقط.',
    'حسابي وليس فتوى. طريقة الحساب تُقترح حسب الدولة ويمكن تغييرها. راجع جهة بلدك عند الشك.',
  ),
  SourceItem(
    'القبلة والبوصلة',
    'اتجاه الدائرة العظمى إلى الكعبة، وتصحيح الانحراف المغناطيسي.',
    'معادلة كروية قياسية. نموذج WMM2025 (NOAA/NCEI وهيئة المسح البريطانية).',
    'WMM: ملك عام (عمل حكومي أمريكي).',
    'اختُبر الاتجاه في 41 مدينة. حساسات الهاتف تتأثر بالمعادن والمغناطيس، فعايِر الهاتف بحركة 8.',
  ),
  SourceItem(
    'قائمة المدن',
    'البحث عن مدينة لاختيار الموقع يدويًا مع منطقتها الزمنية.',
    'GeoNames (geonames.org)، مدن أكثر من 15 ألف نسمة.',
    'Creative Commons Attribution 4.0.',
    'بيانات جغرافية عامة، ليست محتوى دينيًا.',
    url: 'https://www.geonames.org',
  ),
  SourceItem(
    'أذان (Andrewler)',
    'تسجيل أذان مرفق.',
    'Andrewler، Wikimedia Commons (Azan.ogg)، عمل شخصي.',
    'CC BY-SA 4.0 (يجب ذكر المصدر ومشاركة التعديلات بالترخيص نفسه).',
    'لم يراجعها مراجع ديني: الصيغة والأداء غير مُتحقَّق منهما.',
    url: 'https://commons.wikimedia.org/wiki/File:Azan.ogg',
  ),
  SourceItem(
    'الأذان (عاقب عزيز)',
    'تسجيل أذان مرفق.',
    'رفعه Atcovi على Wikimedia Commons، والمؤذن المذكور: Aaqib Azeez.',
    'CC BY-SA 4.0 (يجب ذكر المصدر ومشاركة التعديلات بالترخيص نفسه).',
    'لم يراجعها مراجع ديني: الصيغة والأداء غير مُتحقَّق منهما.',
    url: 'https://commons.wikimedia.org/wiki/File:The_Adhan_-_Muslim_Call_to_Prayer_-_Aaqib_Azeez.mp3',
  ),
  SourceItem(
    'أذان (Aishatu98)',
    'تسجيل أذان مرفق.',
    'Aishatu98، Wikimedia Commons (Adhan.ogg).',
    'CC0 1.0 (نسبه إلى صاحبه تقديرًا).',
    'لم يراجعها مراجع ديني: الصيغة والأداء غير مُتحقَّق منهما.',
    url: 'https://commons.wikimedia.org/wiki/File:Adhan.ogg',
  ),
  SourceItem(
    'أذان (Adam-synagda)',
    'تسجيل أذان مرفق.',
    'Adam-synagda، Wikimedia Commons (Beautiful adhan.ogg).',
    'CC0 1.0 (نسبه إلى صاحبه تقديرًا).',
    'لم يراجعها مراجع ديني: الصيغة والأداء غير مُتحقَّق منهما.',
    url: 'https://commons.wikimedia.org/wiki/File:Beautiful_adhan.ogg',
  ),
  SourceItem(
    'أذان المسجد النبوي (ejaz215)',
    'التسجيل الكامل الأصلي بدون أي تعديل.',
    'ejaz215، Wikimedia Commons وأصله في Freesound.',
    'CC BY 3.0 (يجب ذكر المصدر). بدون تغييرات.',
    'لم يراجعها مراجع ديني: الصيغة والأداء غير مُتحقَّق منهما.',
    url: 'https://commons.wikimedia.org/wiki/File:33937_ejaz215_call-to-prayer-from-the-prophet-s-mo.ogg',
  ),
  SourceItem(
    'أذان المدينة (B9.)',
    'تسجيل أذان مرفق.',
    'رفعه B9. على Wikimedia Commons (Oración Al-Azzan.ogg).',
    'ملك عام كما ذُكر في صفحة Commons، ولم نتحقق من أصل التسجيل بأنفسنا.',
    'لم يراجعها مراجع ديني: الصيغة والأداء غير مُتحقَّق منهما.',
    url: 'https://commons.wikimedia.org/wiki/File:Oraci%C3%B3n_Al-Azzan.ogg',
  ),
  SourceItem(
    'التخويف من النار — ابن رجب الحنبلي',
    'نص الكتاب كاملًا في رف «الجنة والنار» داخل المكتبة، مقسّمًا إلى أبواب وفصول.',
    'نسخة نصية منشورة على المكتبة الإسلامية (islamicbook.ws) لكتاب «التخويف من النار والتعريف بحال دار البوار» لابن رجب الحنبلي.',
    'نص ديني متداول بلا ترخيص حر واضح. يُنشر على أساس «منسوب لمصدره وقابل للإزالة عند الاعتراض».',
    'قيد المراجعة: النص منسوخ من نسخة رقمية ولم يقابله أحد على مطبوعة موثوقة، ولم تعتمده جهة علمية.',
    url: 'https://www.islamicbook.ws/amma/altkhwif-mn-alnar.html',
  ),
  SourceItem(
    'حادي الأرواح إلى بلاد الأفراح (مقتطف) — ابن القيم',
    'الأبواب الخمسة الأولى من الكتاب فقط، في رف «الجنة والنار». ليست النسخة كاملة، وهذا مذكور داخل الكتاب نفسه.',
    'ويكي مصدر العربية (ar.wikisource.org)، صفحة الكتاب وأبوابه الخمسة المنشورة نصًّا.',
    'CC BY-SA، مع نسب النص إلى مساهمي ويكي مصدر. التقسيم إلى فقرات تعديل، ويبقى النص والنسخة المعدلة تحت الرخصة نفسها.',
    'قيد المراجعة: النص منسوخ من ويكي مصدر ولم يقابله أحد على مطبوعة، ولم تعتمده جهة علمية. بقية الأبواب غير متوفرة نصًّا ولذلك لا تظهر.',
    url: 'https://ar.wikisource.org/wiki/حادي_الأرواح_إلى_بلاد_الأفراح',
  ),
  SourceItem(
    'الخلاصة',
    'ما الذي لم يُراجع بعد؟',
    'كل المحتوى الديني في التطبيق.',
    'مفتوح المصدر والترخيص: GPL-3.0 أو أحدث للكود.',
    'لا شيء من المحتوى الديني اعتمدته جهة علمية بعد. سنزيل علامة "قيد المراجعة" فقط بعد توقيع مراجع مؤهل.',
  ),
];

class SourcesScreen extends StatelessWidget {
  const SourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('المصادر والمراجعات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'كل مصدر وترخيص وحالة مراجعة في مكان واحد. هذه الصفحة صريحة بما لم تتم مراجعته.',
            style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
          const Text(
            'رقم النسخة: ${const String.fromEnvironment('BUILD_SHA', defaultValue: 'محلية')}',
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.mail_outline_rounded),
              title: const Text('للتواصل أو الإبلاغ عن مصدر أو طلب إزالة محتوى'),
              subtitle: const Text('appthakkirni@gmail.com', textDirection: TextDirection.ltr),
              trailing: const Icon(Icons.copy_rounded, size: 18),
              onTap: () async {
                await Clipboard.setData(const ClipboardData(text: 'appthakkirni@gmail.com'));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نُسخ البريد')));
                }
              },
            ),
          ),
          const SizedBox(height: 12),
          for (final item in _sourceItems)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(item.what),
                  const SizedBox(height: 8),
                  _line(theme, 'المصدر', item.source),
                  _line(theme, 'الترخيص', item.licence),
                  _line(theme, 'حالة المراجعة', item.status, emphasize: true),
                  if (item.url != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: item.url!));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نُسخ الرابط')));
                          }
                        },
                        icon: const Icon(Icons.link_rounded, size: 18),
                        label: const Text('نسخ الرابط'),
                      ),
                    ),
                ]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _line(ThemeData theme, String label, String value, {bool emphasize = false}) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(text: value, style: emphasize ? TextStyle(color: theme.colorScheme.secondary, fontWeight: FontWeight.w600) : null),
        ])),
      );
}

/// Small unobtrusive marker that opens the sources page.
class SourcesInfoButton extends StatelessWidget {
  const SourcesInfoButton({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'المصادر والمراجعات',
        iconSize: size,
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.info_outline_rounded),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SourcesScreen())),
      );
}
