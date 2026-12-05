# مسودّة الإصدار — Release draft

Draft text for the first direct (sideload) release. Nothing here is published.
The version, the date and the screenshots are filled in only when the final
build is tested on the phone and he says "انشر".

## الاسم والوصف القصير (AR)

**ذَكِّرْنِي — رفيقك اليومي في الذكر والعبادة**

قرآن كريم، مواقيت صلاة وأذان، قبلة، أذكار وأدعية، مكتبة إسلامية، ومتابعة للحفظ.
يعمل بلا إنترنت، بلا حساب، وبلا تتبع، وكل شيء يبقى على جهازك.

## Short description (EN)

**Thakkirni — your quiet daily companion for remembrance and worship**

Quran, prayer times and adhan, qibla, athkar and duas, an Islamic library, and
hifz review. Works offline, with no account and no tracking; everything stays
on your device.

## الوصف الكامل (AR)

تطبيق عربي بسيط، خفيف، ويعمل دون إنترنت:

- **المصحف الشريف**: نص عثماني (تنزيل) بخطوط KFGQPC، بلا تعديل على الخطوط، وتقليب صفحة اختياري.
- **الصلاة والقبلة**: مواقيت الصلاة حسب مدينتك وطريقة الحساب، وأذان كامل، واتجاه القبلة.
- **منبه الفجر**: منبه عادي يوقظك قبل الفجر بوقت تختاره أو عند الأذان، بصوت منبه الهاتف أو صوت الأذان، مع اهتزاز وإيقاف وغفوة.
- **الأذكار والأدعية**: حصن المسلم والأذكار النووية، مع تخريج كل ذكر كما في كتابه.
- **المكتبة الإسلامية**: الأربعون النووية، الأربعون القدسية، رياض الصالحين، التخويف من النار، ومقتطف من حادي الأرواح.
- **القرآن والصوت**: تلاوات لعدد من القرّاء مع مدير تنزيل داخل التطبيق، وتشغيل دون إنترنت بعد التنزيل.
- **حفظ القرآن**: متابعة المراجعة مع تذكير يومي اختياري.
- **الرفيق الروحي**: اختيار اختياري لحالك، مع آية وذكر ودعاء من مكتبة التطبيق، بلا أحكام ولا تشخيص.
- **المصادر**: شاشة تعرض مصدر كل محتوى وترخيصه، ويمكن طلب إزالة أي محتوى.

بلا حساب، بلا إعلانات، بلا تتبع، وبلا إرسال بيانات. التطبيق مجاني ومفتوح المصدر
بترخيص GPL-3.0-or-later.

## Full description (EN)

A small, light Arabic-first app that works offline:

- **Mushaf**: Uthmani Quran text (Tanzil) with unmodified KFGQPC fonts and an optional page-turn animation.
- **Prayer and qibla**: prayer times for your city and calculation method, a full adhan, and the qibla direction.
- **Fajr alarm**: a plain alarm clock that wakes you before Fajr, or at the adhan, with the phone's own alarm tone or the adhan, vibration, stop and snooze.
- **Athkar and duas**: Hisn al-Muslim and al-Adhkar (al-Nawawi), each with the takhrij its book gives.
- **Islamic library**: Nawawi's Forty, the Qudsi Forty, Riyad al-Salihin, al-Takhwif min al-Nar, and an excerpt of Hadi al-Arwah.
- **Recitations**: several reciters with an in-app download manager; plays offline once downloaded.
- **Hifz**: review tracking with one optional daily reminder.
- **Spiritual companion**: an optional check-in that shows a verse and remembrances from the app's own library, with no rulings and no assessment.
- **Sources**: a screen listing where each piece of content comes from and its licence, and how to ask for removal.

No account, no ads, no tracking, nothing sent anywhere. Free and open source
under GPL-3.0-or-later.

## ملاحظات الإصدار (AR) — release notes

الإصدار الأول للتجربة على الجهاز:

- مصحف بنص تنزيل وخطوط KFGQPC، وصفحة بلا زخرفة، وتقليب اختياري.
- ثمانية سمات لونية، وخلفية نقشة اختيارية (مطفأة/خفيفة/متوسطة).
- مكتبة إسلامية بأربعة أرفف، وشاشة مصادر تعرض التخريج والترخيص.
- إصلاح ٧٥ نصًّا تالفًا في كتب الحديث، مع عدّاد للنصوص المخفية.
- الرفيق الروحي: شاشة اختيار الحال، وإعدادات خصوصية، وتذكيران اختياريان (مفقلان افتراضيًا).
- منبه الفجر: منبه عادي مستقل عن الأذان، بإيقاف وغفوة واهتزاز، يعمل والتطبيق مغلق.
- تحسينات في استهلاك البطارية: لا شيء يعمل والتطبيق مغلق.

## Release notes (EN)

First build for device testing:

- Mushaf with Tanzil text and KFGQPC fonts, plain page without ornament, optional page turn.
- Eight colour themes, optional pattern backdrop (off/light/medium).
- Islamic library with four shelves, plus a sources screen with takhrij and licences.
- Repaired 75 corrupted hadith texts, with a counter for hidden records.
- Companion: check-in view, privacy settings, and two optional reminders (off by default).
- Fajr alarm: a plain alarm clock separate from the adhan, with stop, snooze and vibration, working with the app closed.
- Battery work: nothing runs while the app is closed.

## سياسة الخصوصية — privacy statement

The site already carries it: `site/privacy.html`, dated December 3, 2026.
Only the date changes on release day, together with any new permission the
final build asks for. The list below is what that page promises, kept here so
the build can be checked against it:

- No account and no sign-in.
- No tracking, no analytics, no ads.
- Nothing you do is sent to any server; what you save (hifz progress, check-in, settings) stays on your device.
- Location is used only to compute prayer times and qibla; it is not stored or sent.
- Audio is downloaded from public links only when you ask for it, and stays on your device.
- You can clear anything you saved from inside the app at any time.

The final build also asks for the full-screen intent permission, used only to show the Fajr alarm on the lock screen. It sends nothing anywhere.

## ما ينقص قبل النشر — still missing before publishing

1. لقطات شاشة من الجهاز (GitHub page + release notes) — تحتاج جهازك.
2. رقم الإصدار النهائي، وتاريخ النشر في site/privacy.html (حاليًا December 3, 2026).
3. صفحة المشاركة (GitHub Pages) — مبنية كمسودّة، ولا تُفعّل إلا بموافقتك.
4. نتيجة اختبارك على الجهاز: تمّت في 6 ديسمبر على نسخة الاختبار، ونجحت البنود السبعة كلها بما فيها منبه الفجر. يبقى سطر «الخط الأبيض» إن ظهر عندك.
