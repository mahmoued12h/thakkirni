#!/usr/bin/env python3
"""Remove the static home-screen hadith until it passes the reviewed-content pipeline."""
from pathlib import Path

path = Path("project/lib/features/home/presentation/home_screen.dart")
source = path.read_text(encoding="utf-8")
unreviewed_card = """      Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(appText(context, 'حديث اليوم', 'Hadith of the day'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        SizedBox(height: 8), Text('«أحب الأعمال إلى الله أدومها وإن قل»'),
        SizedBox(height: 6), Text('المصدر: صحيح البخاري وصحيح مسلم', style: TextStyle(fontSize: 12, color: Colors.grey)),
      ]))),"""
count = source.count(unreviewed_card)
if count == 1:
    source = source.replace(unreviewed_card, "", 1)
elif "حديث اليوم" not in source and "Hadith of the day" not in source:
    print("Static home hadith card is already absent; skipping.")
else:
    raise SystemExit(f"Expected one static hadith card or confirmed absence, found {count}")
path.write_text(source, encoding="utf-8")
print("Removed the static home-screen hadith; reviewed-content publication remains the only source for religious text.")
