import 'package:dio/dio.dart';

/// Thin adapter for an application-owned backend proxy. Never put a Quran
/// Foundation client_secret in the Flutter app. The backend must perform OAuth2,
/// token caching, and attach x-auth-token + x-client-id to Quran Foundation calls.
class QuranContentGateway {
  QuranContentGateway({required this.backendBaseUrl, Dio? dio})
      : _dio = dio ?? Dio(BaseOptions(baseUrl: backendBaseUrl));

  final String backendBaseUrl;
  final Dio _dio;

  Future<Map<String, dynamic>> fetchChapters() async {
    final response = await _dio.get<Map<String, dynamic>>('/quran/chapters');
    final data = response.data;
    if (data == null || data['chapters'] is! List) {
      throw const FormatException('Backend returned an invalid chapters response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchSurahTafsir({
    required int resourceId,
    required int chapterNumber,
    int page = 1,
    int perPage = 50,
  }) => fetchTafsirByChapter(
        resourceId: resourceId,
        chapterNumber: chapterNumber,
        page: page,
        perPage: perPage,
      );

  Future<Map<String, dynamic>> fetchUthmaniVerses({
    required int chapterNumber,
    int page = 1,
    int perPage = 50,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/chapters/$chapterNumber/verses',
      queryParameters: {'script': 'uthmani', 'page': page, 'per_page': perPage},
    );
    final data = response.data;
    if (data == null || (data['verses'] is! List && data['verses'] is! Map)) {
      throw const FormatException('Backend returned an invalid Uthmani verses response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchHadithReferences({
    required String ayahKey,
    String language = 'ar',
  }) async {
    if (!RegExp(r'^([1-9][0-9]*):([1-9][0-9]*)
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/tafsir-resources',
      queryParameters: {'language': language},
    );
    final data = response.data;
    if (data == null || data['tafsirs'] is! List) {
      throw const FormatException('Backend returned an invalid tafsir resources response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchTafsirByChapter({
    required int resourceId,
    required int chapterNumber,
    int page = 1,
    int perPage = 50,
  }) async {
    if (resourceId <= 0 || chapterNumber < 1 || chapterNumber > 114) {
      throw ArgumentError('Invalid tafsir resource or chapter number.');
    }
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/tafsirs/$resourceId/by_chapter/$chapterNumber',
      queryParameters: {'page': page, 'per_page': perPage},
    );
    final data = response.data;
    if (data == null || (data['tafsirs'] is! List && data['tafsirs'] is! Map)) {
      throw const FormatException('Backend returned an invalid tafsir chapter response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchChapterReciters({String language = 'ar'}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/chapter-reciters',
      queryParameters: {'language': language},
    );
    final data = response.data;
    if (data == null || data['reciters'] is! List) {
      throw const FormatException('Backend returned an invalid chapter reciters response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchChapterRecitation({
    required int reciterId,
    required int chapterNumber,
    bool includeSegments = false,
  }) async {
    if (reciterId <= 0 || chapterNumber < 1 || chapterNumber > 114) {
      throw ArgumentError('Invalid reciter or chapter number.');
    }
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/chapter-recitations/$reciterId/$chapterNumber',
      queryParameters: {'segments': includeSegments},
    );
    final data = response.data;
    if (data == null || data['audio_file'] is! Map) {
      throw const FormatException('Backend returned an invalid chapter audio response.');
    }
    return data;
  }


  Future<Map<String, dynamic>> fetchContentSync({
    required String resources,
    bool bootstrap = false,
    String? syncToken,
    String? nextPageUrl,
    int perPage = 100,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/content-sync',
      queryParameters: {
        if (resources.isNotEmpty) 'resources': resources,
        if (bootstrap) 'bootstrap': true,
        if (syncToken != null) 'sync_token': syncToken,
        if (nextPageUrl != null) 'next_page_url': nextPageUrl,
        'per_page': perPage,
      },
    );
    final data = response.data;
    if (data == null || data['sync'] is! Map) {
      throw const FormatException('Backend returned an invalid Content Sync response.');
    }
    return Map<String, dynamic>.from(data['sync'] as Map);
  }

  Future<Map<String, dynamic>> fetchContentSnapshot({required String snapshotUrl}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/content-snapshot',
      queryParameters: {'snapshot_url': snapshotUrl},
    );
    final data = response.data;
    if (data == null || data['records'] is! List) {
      throw const FormatException('Backend returned an invalid content snapshot.');
    }
    return data;
  }

}
).hasMatch(ayahKey)) {
      throw ArgumentError('Ayah key must use chapter:verse format.');
    }
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/ayahs/$ayahKey/hadith-references',
      queryParameters: {'language': language},
    );
    final data = response.data;
    if (data == null || data['hadith_references'] is! List) {
      throw const FormatException('Backend returned invalid hadith references.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchAyahHadiths({
    required String ayahKey,
    String language = 'ar',
    int page = 1,
    int limit = 4,
  }) async {
    if (!RegExp(r'^([1-9][0-9]*):([1-9][0-9]*)
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/tafsir-resources',
      queryParameters: {'language': language},
    );
    final data = response.data;
    if (data == null || data['tafsirs'] is! List) {
      throw const FormatException('Backend returned an invalid tafsir resources response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchTafsirByChapter({
    required int resourceId,
    required int chapterNumber,
    int page = 1,
    int perPage = 50,
  }) async {
    if (resourceId <= 0 || chapterNumber < 1 || chapterNumber > 114) {
      throw ArgumentError('Invalid tafsir resource or chapter number.');
    }
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/tafsirs/$resourceId/by_chapter/$chapterNumber',
      queryParameters: {'page': page, 'per_page': perPage},
    );
    final data = response.data;
    if (data == null || (data['tafsirs'] is! List && data['tafsirs'] is! Map)) {
      throw const FormatException('Backend returned an invalid tafsir chapter response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchChapterReciters({String language = 'ar'}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/chapter-reciters',
      queryParameters: {'language': language},
    );
    final data = response.data;
    if (data == null || data['reciters'] is! List) {
      throw const FormatException('Backend returned an invalid chapter reciters response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchChapterRecitation({
    required int reciterId,
    required int chapterNumber,
    bool includeSegments = false,
  }) async {
    if (reciterId <= 0 || chapterNumber < 1 || chapterNumber > 114) {
      throw ArgumentError('Invalid reciter or chapter number.');
    }
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/chapter-recitations/$reciterId/$chapterNumber',
      queryParameters: {'segments': includeSegments},
    );
    final data = response.data;
    if (data == null || data['audio_file'] is! Map) {
      throw const FormatException('Backend returned an invalid chapter audio response.');
    }
    return data;
  }


  Future<Map<String, dynamic>> fetchContentSync({
    required String resources,
    bool bootstrap = false,
    String? syncToken,
    String? nextPageUrl,
    int perPage = 100,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/content-sync',
      queryParameters: {
        if (resources.isNotEmpty) 'resources': resources,
        if (bootstrap) 'bootstrap': true,
        if (syncToken != null) 'sync_token': syncToken,
        if (nextPageUrl != null) 'next_page_url': nextPageUrl,
        'per_page': perPage,
      },
    );
    final data = response.data;
    if (data == null || data['sync'] is! Map) {
      throw const FormatException('Backend returned an invalid Content Sync response.');
    }
    return Map<String, dynamic>.from(data['sync'] as Map);
  }

  Future<Map<String, dynamic>> fetchContentSnapshot({required String snapshotUrl}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/content-snapshot',
      queryParameters: {'snapshot_url': snapshotUrl},
    );
    final data = response.data;
    if (data == null || data['records'] is! List) {
      throw const FormatException('Backend returned an invalid content snapshot.');
    }
    return data;
  }

}
).hasMatch(ayahKey) ||
        page < 1 || limit < 1 || limit > 5) {
      throw ArgumentError('Invalid ayah key or hadith pagination.');
    }
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/ayahs/$ayahKey/hadiths',
      queryParameters: {'language': language, 'page': page, 'limit': limit},
    );
    final data = response.data;
    if (data == null || data['hadiths'] is! List) {
      throw const FormatException('Backend returned invalid ayah hadiths.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchTafsirResources({String language = 'ar'}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/tafsir-resources',
      queryParameters: {'language': language},
    );
    final data = response.data;
    if (data == null || data['tafsirs'] is! List) {
      throw const FormatException('Backend returned an invalid tafsir resources response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchTafsirByChapter({
    required int resourceId,
    required int chapterNumber,
    int page = 1,
    int perPage = 50,
  }) async {
    if (resourceId <= 0 || chapterNumber < 1 || chapterNumber > 114) {
      throw ArgumentError('Invalid tafsir resource or chapter number.');
    }
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/tafsirs/$resourceId/by_chapter/$chapterNumber',
      queryParameters: {'page': page, 'per_page': perPage},
    );
    final data = response.data;
    if (data == null || (data['tafsirs'] is! List && data['tafsirs'] is! Map)) {
      throw const FormatException('Backend returned an invalid tafsir chapter response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchChapterReciters({String language = 'ar'}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/chapter-reciters',
      queryParameters: {'language': language},
    );
    final data = response.data;
    if (data == null || data['reciters'] is! List) {
      throw const FormatException('Backend returned an invalid chapter reciters response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> fetchChapterRecitation({
    required int reciterId,
    required int chapterNumber,
    bool includeSegments = false,
  }) async {
    if (reciterId <= 0 || chapterNumber < 1 || chapterNumber > 114) {
      throw ArgumentError('Invalid reciter or chapter number.');
    }
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/chapter-recitations/$reciterId/$chapterNumber',
      queryParameters: {'segments': includeSegments},
    );
    final data = response.data;
    if (data == null || data['audio_file'] is! Map) {
      throw const FormatException('Backend returned an invalid chapter audio response.');
    }
    return data;
  }


  Future<Map<String, dynamic>> fetchContentSync({
    required String resources,
    bool bootstrap = false,
    String? syncToken,
    String? nextPageUrl,
    int perPage = 100,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/content-sync',
      queryParameters: {
        if (resources.isNotEmpty) 'resources': resources,
        if (bootstrap) 'bootstrap': true,
        if (syncToken != null) 'sync_token': syncToken,
        if (nextPageUrl != null) 'next_page_url': nextPageUrl,
        'per_page': perPage,
      },
    );
    final data = response.data;
    if (data == null || data['sync'] is! Map) {
      throw const FormatException('Backend returned an invalid Content Sync response.');
    }
    return Map<String, dynamic>.from(data['sync'] as Map);
  }

  Future<Map<String, dynamic>> fetchContentSnapshot({required String snapshotUrl}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/quran/content-snapshot',
      queryParameters: {'snapshot_url': snapshotUrl},
    );
    final data = response.data;
    if (data == null || data['records'] is! List) {
      throw const FormatException('Backend returned an invalid content snapshot.');
    }
    return data;
  }

}
