import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/widget/home_widget_sync.dart';

void main() {
  test('widget uses verse keys only, no typed Quran text', () {
    for (final k in widgetVerseKeys) {
      expect(RegExp(r'^\d{1,3}:\d{1,3}$').hasMatch(k), isTrue);
    }
    expect(widgetItemsKey, 'widget_items_v1');
  });
}
