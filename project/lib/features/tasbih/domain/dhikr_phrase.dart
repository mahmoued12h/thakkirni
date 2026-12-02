// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
class DhikrPhrase {
  const DhikrPhrase({required this.id, required this.text, this.target = 33});
  final String id;
  final String text;
  final int target;
}

const defaultDhikrPhrases = <DhikrPhrase>[
  DhikrPhrase(id: 'subhanallah', text: 'سبحان الله'),
  DhikrPhrase(id: 'alhamdulillah', text: 'الحمد لله'),
  DhikrPhrase(id: 'allahuakbar', text: 'الله أكبر'),
  DhikrPhrase(id: 'salawat', text: 'اللهم صل وسلم على نبينا محمد', target: 100),
  DhikrPhrase(id: 'istighfar', text: 'أستغفر الله وأتوب إليه', target: 100),
  DhikrPhrase(id: 'tasbih_azim', text: 'سبحان الله وبحمده سبحان الله العظيم', target: 100),
];
