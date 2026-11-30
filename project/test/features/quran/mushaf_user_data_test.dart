import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thakkirni/features/quran/domain/mushaf_user_data.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('last page defaults to 1 and is clamped to 1..604', () async {
    final data = await MushafUserData.open();
    expect(data.lastPage, 1);
    await data.saveLastPage(300);
    expect(data.lastPage, 300);
    await data.saveLastPage(9999);
    expect(data.lastPage, 604);
    await data.saveLastPage(-4);
    expect(data.lastPage, 1);
  });

  test('toggle adds then removes a bookmark', () async {
    final data = await MushafUserData.open();
    final bookmark = MushafBookmark(
        surah: 2, ayah: 255, page: 42, createdAt: DateTime(2026, 12, 1));
    expect(await data.toggleBookmark(bookmark), isTrue);
    expect(data.isBookmarked(2, 255), isTrue);
    expect(data.bookmarks, hasLength(1));
    expect(await data.toggleBookmark(bookmark), isFalse);
    expect(data.isBookmarked(2, 255), isFalse);
  });

  test('newest bookmark comes first and survives a reopen', () async {
    final data = await MushafUserData.open();
    await data.toggleBookmark(MushafBookmark(
        surah: 1, ayah: 1, page: 1, createdAt: DateTime(2026, 12, 1)));
    await data.toggleBookmark(MushafBookmark(
        surah: 2, ayah: 2, page: 2, createdAt: DateTime(2026, 12, 2)));
    final reopened = await MushafUserData.open();
    expect(reopened.bookmarks.first.key, '2:2');
  });

  test('corrupt stored data is ignored instead of crashing', () async {
    SharedPreferences.setMockInitialValues({'mushaf_bookmarks_v1': '{not json'});
    final data = await MushafUserData.open();
    expect(data.bookmarks, isEmpty);
  });
}
