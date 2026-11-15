import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:convert';
part 'app_database.g.dart';

class TasbihLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get phraseId => text()();
  TextColumn get phraseText => text()();
  IntColumn get count => integer().withDefault(const Constant(1))();
  TextColumn get dateKey => text()();
  DateTimeColumn get updatedAt => dateTime()();
}

class AthkarProgress extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get itemId => text()();
  TextColumn get category => text()();
  IntColumn get remaining => integer()();
  TextColumn get dateKey => text()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  List<Set<Column>> get uniqueKeys => [{itemId, dateKey}];
}

class Bookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get surahNumber => integer()();
  IntColumn get ayahNumber => integer()();
  TextColumn get label => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

class QuranChapters extends Table {
  IntColumn get chapterNumber => integer()();
  TextColumn get arabicName => text()();
  TextColumn get transliteratedName => text()();
  TextColumn get revelationPlace => text()();
  IntColumn get versesCount => integer()();
  @override
  Set<Column> get primaryKey => {chapterNumber};
}

class QuranAyahs extends Table {
  IntColumn get id => integer()();
  IntColumn get chapterNumber => integer()();
  IntColumn get ayahNumber => integer()();
  TextColumn get verseKey => text()();
  TextColumn get textUthmani => text()();
  TextColumn get searchText => text()();
  IntColumn get pageNumber => integer().nullable()();
  IntColumn get juzNumber => integer().nullable()();
  @override
  Set<Column> get primaryKey => {id};
  @override
  List<Set<Column>> get uniqueKeys => [{verseKey}];
}

class QuranFoundationContentRows extends Table {
  TextColumn get resourceGroup => text()();
  IntColumn get resourceId => integer()();
  TextColumn get recordType => text()();
  TextColumn get recordKey => text()();
  TextColumn get dataJson => text()();
  @override
  Set<Column> get primaryKey => {resourceGroup, resourceId, recordType, recordKey};
}

class QuranTafsirEntries extends Table {
  TextColumn get entryId => text()();
  TextColumn get verseKey => text()();
  TextColumn get tafsirId => text()();
  TextColumn get tafsirName => text()();
  TextColumn get tafsirContent => text().named('text')();
  TextColumn get sourceId => text()();
  IntColumn get startVerseId => integer().nullable()();
  IntColumn get endVerseId => integer().nullable()();
  @override
  Set<Column> get primaryKey => {entryId};
}

class ContentSourceRegistry extends Table {
  TextColumn get sourceId => text()();
  TextColumn get contentType => text()();
  TextColumn get publisher => text()();
  TextColumn get edition => text()();
  TextColumn get license => text()();
  TextColumn get sourceUrl => text()();
  TextColumn get sha256 => text()();
  TextColumn get verificationStatus => text()();
  DateTimeColumn get retrievedAt => dateTime()();
  DateTimeColumn get verifiedAt => dateTime().nullable()();
  TextColumn get reviewer => text().nullable()();
  TextColumn get notes => text().nullable()();
  @override
  Set<Column> get primaryKey => {sourceId};
}

class QuranAudioCache extends Table {
  TextColumn get cacheKey => text()();
  IntColumn get reciterId => integer()();
  TextColumn get reciterName => text()();
  IntColumn get chapterNumber => integer()();
  TextColumn get audioUrl => text()();
  IntColumn get audioFileId => integer().nullable()();
  TextColumn get localPath => text().nullable()();
  IntColumn get fileSizeBytes => integer().nullable()();
  DateTimeColumn get cachedAt => dateTime().nullable()();
  @override
  Set<Column> get primaryKey => {cacheKey};
}

class LocalQuranAudioFiles extends Table {
  TextColumn get cacheKey => text()();
  IntColumn get chapterNumber => integer()();
  TextColumn get fileName => text()();
  TextColumn get localPath => text()();
  IntColumn get fileSizeBytes => integer()();
  DateTimeColumn get importedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {cacheKey};
}

class QuranReadingPositions extends Table {
  TextColumn get profileId => text()();
  TextColumn get verseKey => text()();
  IntColumn get pageNumber => integer().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {profileId};
}



/// Curated, source-attributed adhkar. Only reviewed records are seeded.
class AthkarCatalog extends Table {
  TextColumn get itemId => text()();
  TextColumn get category => text()();
  TextColumn get title => text()();
  TextColumn get arabicText => text()();
  IntColumn get repeatCount => integer().withDefault(const Constant(1))();
  TextColumn get virtue => text().nullable()();
  TextColumn get sourceReference => text()();
  TextColumn get sourceId => text()();
  TextColumn get verificationStatus => text()();
  @override
  Set<Column> get primaryKey => {itemId};
}

/// Selected hadith excerpts with explicit narrator, collection and grading.
class HadithCatalog extends Table {
  TextColumn get hadithId => text()();
  TextColumn get arabicText => text()();
  TextColumn get narrator => text()();
  TextColumn get collectionReference => text()();
  TextColumn get grade => text()();
  TextColumn get topic => text()();
  TextColumn get sourceId => text()();
  TextColumn get verificationStatus => text()();
  @override
  Set<Column> get primaryKey => {hadithId};
}



class TasbihSessionStates extends Table {
  TextColumn get phraseId => text()();
  IntColumn get count => integer().withDefault(const Constant(0))();
  TextColumn get dateKey => text()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {phraseId};
}

class CustomDhikrPhrases extends Table {
  TextColumn get phraseId => text()();
  TextColumn get phraseText => text()();
  IntColumn get target => integer().withDefault(const Constant(33))();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {phraseId};
}

class NightPrayerLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get dateKey => text()();
  IntColumn get qiyamRakaat => integer().withDefault(const Constant(0))();
  IntColumn get witrRakaat => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  List<Set<Column>> get uniqueKeys => [{dateKey}];
}

class QuranDailyLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get dateKey => text()();
  IntColumn get readingSessions => integer().withDefault(const Constant(0))();
  IntColumn get pagesRead => integer().withDefault(const Constant(0))();
  IntColumn get khatmahCompletions => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  List<Set<Column>> get uniqueKeys => [{dateKey}];
}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [TasbihLogs, AthkarProgress, Bookmarks, AppSettings, QuranChapters, QuranAyahs, QuranTafsirEntries, ContentSourceRegistry, QuranFoundationContentRows, QuranReadingPositions, QuranAudioCache, LocalQuranAudioFiles, AthkarCatalog, HadithCatalog, CustomDhikrPhrases, TasbihSessionStates, NightPrayerLogs, QuranDailyLogs])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  @override
  int get schemaVersion => 11;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(quranChapters);
        await m.createTable(quranAyahs);
        await m.createTable(quranTafsirEntries);
        await m.createTable(contentSourceRegistry);
        await m.createTable(quranReadingPositions);
      }
      if (from < 3) {
        await m.createTable(quranAudioCache);
      }
      if (from >= 2 && from < 4) {
        await m.addColumn(quranTafsirEntries, quranTafsirEntries.startVerseId);
        await m.addColumn(quranTafsirEntries, quranTafsirEntries.endVerseId);
      }
      if (from >= 3 && from < 5) {
        await m.addColumn(quranAudioCache, quranAudioCache.audioFileId);
      }
      if (from < 6) {
        await m.createTable(localQuranAudioFiles);
      }
      if (from < 7) {
        await m.createTable(athkarCatalog);
        await m.createTable(hadithCatalog);
      }
      if (from < 8) {
        await m.createTable(customDhikrPhrases);
      }
      if (from < 9) {
        await m.createTable(tasbihSessionStates);
      }
      if (from < 10) {
        await m.createTable(nightPrayerLogs);
        await m.createTable(quranDailyLogs);
      }
      if (from < 11) {
        await m.createTable(quranFoundationContentRows);
      }
    },
  );

  /// Atomically replaces one Quran Foundation Content Sync resource snapshot.
  Future<void> replaceQfResourceSnapshot({
    required String group,
    required int resourceId,
    required List<Map<String, dynamic>> records,
  }) async {
    final rows = <QuranFoundationContentRowsCompanion>[];
    for (final record in records) {
      final type = record['record_type']?.toString();
      final rawKey = record['id'] ?? record['record_key'];
      if (type == null || type.isEmpty || rawKey == null) {
        throw const FormatException('Quran Foundation snapshot contains a row without record_type/id.');
      }
      rows.add(QuranFoundationContentRowsCompanion.insert(
        resourceGroup: group,
        resourceId: resourceId,
        recordType: type,
        recordKey: rawKey.toString(),
        dataJson: jsonEncode(record),
      ));
    }
    await transaction(() async {
      await (delete(quranFoundationContentRows)
        ..where((row) => row.resourceGroup.equals(group) & row.resourceId.equals(resourceId))).go();
      if (rows.isNotEmpty) {
        await batch((b) => b.insertAll(quranFoundationContentRows, rows));
      }
    });
  }

  Future<void> applyQfResourceMutation(Map<String, dynamic> mutation) async {
    final group = mutation['resource_group']?.toString();
    final resourceId = (mutation['resource_id'] as num?)?.toInt();
    final type = mutation['type']?.toString();
    if (group == null || resourceId == null || type == null) {
      throw const FormatException('Invalid Quran Foundation Content Sync mutation.');
    }
    if (type == 'RESOURCE_DELETE') {
      await (delete(quranFoundationContentRows)
        ..where((row) => row.resourceGroup.equals(group) & row.resourceId.equals(resourceId))).go();
      return;
    }
    if (type == 'RESOURCE_UPDATE') return;
    final recordType = mutation['record_type']?.toString();
    final recordKey = mutation['record_key']?.toString();
    if (recordType == null || recordKey == null) {
      throw const FormatException('Quran Foundation row mutation has no record_type/record_key.');
    }
    if (type == 'ROW_DELETE') {
      await (delete(quranFoundationContentRows)..where((row) =>
        row.resourceGroup.equals(group) & row.resourceId.equals(resourceId) &
        row.recordType.equals(recordType) & row.recordKey.equals(recordKey))).go();
      return;
    }
    if (type == 'ROW_CREATE' || type == 'ROW_UPDATE') {
      final data = mutation['data'];
      if (data is! Map) throw const FormatException('Quran Foundation row mutation has no data object.');
      final row = Map<String, dynamic>.from(data);
      await into(quranFoundationContentRows).insertOnConflictUpdate(
        QuranFoundationContentRowsCompanion.insert(
          resourceGroup: group,
          resourceId: resourceId,
          recordType: recordType,
          recordKey: recordKey,
          dataJson: jsonEncode(row),
        ),
      );
    }
  }

  Future<List<Map<String, dynamic>>> getQfResourceRecords(String group, int resourceId) async {
    final rows = await (select(quranFoundationContentRows)
      ..where((row) => row.resourceGroup.equals(group) & row.resourceId.equals(resourceId))
      ..orderBy([(row) => OrderingTerm.asc(row.recordType), (row) => OrderingTerm.asc(row.recordKey)])).get();
    return rows.map((row) => Map<String, dynamic>.from(jsonDecode(row.dataJson) as Map)).toList();
  }

  Future<int> incrementDhikr(String phraseId, String phraseText) async {
    final now = DateTime.now();
    final dateKey = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return transaction(() async {
      final existing = await (select(tasbihLogs)
            ..where((t) => t.phraseId.equals(phraseId) & t.dateKey.equals(dateKey)))
          .getSingleOrNull();
      if (existing == null) {
        return into(tasbihLogs).insert(TasbihLogsCompanion.insert(
          phraseId: phraseId, phraseText: phraseText, dateKey: dateKey, updatedAt: now,
        ));
      }
      await (update(tasbihLogs)..where((t) => t.id.equals(existing.id))).write(
        TasbihLogsCompanion(count: Value(existing.count + 1), updatedAt: Value(now)),
      );
      return existing.id;
    });
  }

  String _todayDateKey() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<int> loadTasbihSessionCount(String phraseId) async {
    final row = await (select(tasbihSessionStates)
      ..where((t) => t.phraseId.equals(phraseId) & t.dateKey.equals(_todayDateKey())))
      .getSingleOrNull();
    return row?.count ?? 0;
  }

  Future<void> saveTasbihSessionCount(String phraseId, int count) async {
    final now = DateTime.now();
    await into(tasbihSessionStates).insertOnConflictUpdate(
      TasbihSessionStatesCompanion.insert(
        phraseId: phraseId,
        count: Value(count),
        dateKey: _todayDateKey(),
        updatedAt: now,
      ),
    );
  }

  Stream<List<TasbihLog>> watchTodayLogs() {
    final now = DateTime.now();
    final key = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return (select(tasbihLogs)..where((t) => t.dateKey.equals(key))).watch();
  }
}

LazyDatabase _openConnection() => LazyDatabase(() async {
  final directory = await getApplicationDocumentsDirectory();
  final file = File(p.join(directory.path, 'thakkirni.sqlite'));
  return NativeDatabase.createInBackground(file);
});
