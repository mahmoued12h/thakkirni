# Thakkirni — Athkar & Hadith Content Review

## Release gate

The bundled records in this stage are **development seed data only**. Their source references are recorded, but every record remains `pending_editorial_review`. The UI displays that state. Do not change it to an approved/verified state merely because a website displays the same narration.

Before public release, a qualified reviewer must:

1. Compare the complete Arabic text, including diacritics and punctuation, with the selected printed edition or an authorized digital edition.
2. Confirm the narrator, source collection, hadith number, and any quoted excerpt boundaries.
3. Confirm the stated count and the time category (morning/evening) against the narration itself.
4. Record the reviewer identity, edition/printing details, review date, and any notes in `ContentSourceRegistry`.
5. Recompute the SHA-256 digest after the exact approved text is frozen.
6. Only then set the record's verification state to the project's approved value and publish the content manifest.

## Seed records in this stage

- Sayyid al-Istighfar: Sahih al-Bukhari 6306; displayed in morning and evening categories.
- `Subhan Allah wa bihamdihi` 100 times on morning and evening: Sahih Muslim 2692.
- Two phrases beloved to the Most Merciful: Sahih al-Bukhari 6406 and Sahih Muslim 2694.
- Excerpt `الصلاة على وقتها`: Sahih al-Bukhari 527 and Sahih Muslim 85.

The references were checked against the source pages during implementation. This is not a substitute for an edition-level scholarly review of the bundled Arabic text.

## API and licensing constraints

Sunnah.com states that its API requires an API key, exposes only a portion of its data, and that the offline dump is not currently available. Do not scrape the site or bundle whole collections from it. Use its API only under its published access terms and only for data returned to the authorized account. Record redistribution/licensing permission separately before bundling any third-party dataset.

## Local persistence

- `AthkarCatalog`: approved or pending dhikr text, category, target count, source reference and status.
- `HadithCatalog`: excerpt, narrator, collection reference, grade and status.
- `AthkarProgress`: per-device daily remaining count keyed by item ID and local date.
- `ContentSourceRegistry`: source URL, edition, license note, SHA-256, retrieval/review dates, reviewer and status.

### سياسة الأدعية والسنن المهجورة — 2026-11-13

#### الأدعية من القرآن الكريم
- تُجمع الأدعية القرآنية من نص المصحف المعتمد فقط، مع تسجيل السورة ورقم الآية والنص الحرفي كما في النسخة المعتمدة.
- يضاف وسم «دعاء قرآني» مع سياق مختصر غير تفسيري، ولا يُنسب للآية فضل أو عدد تكرار أو وقت مخصوص إلا بدليل مستقل صحيح.
- لا يُعاد تشكيل النص أو تهذيبه أو اختصاره بطريقة تغيّر ألفاظ الآية. يمكن إظهار جزء مقتبس مع بيان أنه مقتطف ورابط/مرجع الآية.

#### الأدعية الواردة في السنة
- تشمل الأدعية النبوية الثابتة في الصحيحين أولًا، ثم السنن الأربعة وغيرها من دواوين السنة المعتمدة عند الحاجة.
- لكل دعاء سجل مستقل: النص العربي، الراوي، المصدر والكتاب/الباب ورقم الحديث بحسب طبعة محددة، درجة الحديث، حكم العالم الناقد ومصدر الحكم، مناسبة الدعاء إن ثبتت، وعدد التكرار/الوقت إن ثبت بدليل.
- لا يُعرض دعاء من رواية ضعيفة على أنه سنة ثابتة. يمكن لاحقًا توفير قسم منفصل للروايات المختلف فيها فقط إذا وافق المستخدم على ذلك، مع إظهار الخلاف بوضوح؛ الافتراضي هو الاقتصار على الصحيح والحسن الثابت.
- لا تُستنتج مناسبة الدعاء أو فضيلته أو عدد تكراره من مجرد ورود ألفاظه في حديث.

#### السنن المهجورة
- المقصود بها هنا أعمال أو هيئات/آداب ثبتت بنص صحيح أو حسن، وليس كل فعل غير شائع أو كل منشور متداول.
- لا يوصف عمل بأنه «سنة مهجورة» إلا بعد التحقق من: أصل الحديث، درجته، دلالة النص على الفعل، ثبوت النسبة، وعدم وجود قيد أو سياق يغيّر الحكم.
- سجّل لكل عنصر: الوصف العملي المحايد، الدليل بلفظه، الراوي، التخريج الدقيق، درجة الحديث ومصدر الحكم، شرحًا مختصرًا من مصدر علمي معتبر، وأي اختلاف فقهي معتبر.
- تجنب لغة التبديع أو التخطئة أو الجزم بأن ترك العمل إثم. اعرضه باعتباره «عملًا ثابتًا يُستحب التذكير به» عند تحقق شروطه، مع فصل الحديث عن الاستنباط الفقهي.
- لا تضع عددًا أو وقتًا أو فضلًا أو طريقة أداء إلا إذا نص عليه دليل ثابت.

#### مصادر التحقق
- الأولوية لصحيح البخاري وصحيح مسلم، ثم سنن أبي داود والترمذي والنسائي وابن ماجه مع التحقق من درجة كل رواية على حدة.
- تستخدم أحكام محققين معروفين ومراجع علمية معتبرة، ويُسجل اسم صاحب الحكم والمرجع والطبعة/الرابط. مواقع عرض الحديث مفيدة للمقابلة والوصول، لكنها ليست وحدها جهة اعتماد شرعي.
- يمنع نسخ قواعد بيانات أو محتوى رقمي كامل من مواقع خارجية دون إذن وترخيص واضح.

#### بوابة النشر
- كل الأدعية والسنن المهجورة الجديدة تبقى `pending_editorial_review` حتى تكتمل مقابلة النص، التخريج، الدرجة، والسياق، ويعتمدها مراجع مؤهل موثق الاسم والتاريخ.
- لا تُنشأ نصوص دينية أو فوائد أو أعداد تكرار بواسطة الذكاء الاصطناعي. يمكن استخدامه للبحث والتنظيم فقط، ثم مراجعة بشرية للمحتوى.
- هذه السياسة توسع نطاق المحتوى المستهدف ولا تعني أن أي عنصر بعينه قد حصل على اعتماد أو أُضيف إلى التطبيق.

