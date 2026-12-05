// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:async';
import 'dart:isolate';

import '../domain/arabic_search_normalizer.dart';
import 'smart_search.dart';

/// One searchable section. [sources] is the text used for exact word matching
/// (normalised inside the worker); [displays] is what the smart index reads.
class SearchSectionData {
  const SearchSectionData(this.sources, this.displays);
  final List<String> sources;
  final List<String> displays;
}

/// Result of one query: row numbers per section plus spelling help.
class SearchAnswer {
  const SearchAnswer(this.sections, this.suggestions, this.near);
  final List<List<int>> sections;
  final List<String> suggestions;
  final List<int> near;
}

/// Runs index building and every query in a separate isolate, so typing and
/// scrolling stay smooth. Nothing is stored on disk; the worker is stopped
/// with [dispose] and its memory goes back to the system.
class SearchWorker {
  SearchWorker._(this._sections);

  final List<SearchSectionData> _sections;
  final ReceivePort _port = ReceivePort();
  final Map<int, Completer<SearchAnswer>> _waiting = {};
  final Completer<void> _built = Completer<void>();
  Isolate? _isolate;
  SendPort? _commands;
  int _next = 0;
  bool _disposed = false;

  /// Builds the indexes in the worker. The section order is the caller's;
  /// section 0 is the Quran. Completes when the worker is ready to answer.
  static Future<SearchWorker> start(List<SearchSectionData> sections) async {
    final worker = SearchWorker._(sections);
    worker._port.listen(worker._onMessage);
    worker._isolate = await Isolate.spawn(_entry, worker._port.sendPort);
    await worker._built.future;
    return worker;
  }

  void _onMessage(dynamic message) {
    if (message is SendPort) {
      _commands = message;
      message.send([
        'build',
        _port.sendPort,
        [for (final s in _sections) s.sources],
        [for (final s in _sections) s.displays],
      ]);
    } else if (message is List && message.isNotEmpty) {
      if (message[0] == 'built') {
        if (!_built.isCompleted) _built.complete();
      } else if (message[0] == 'answer') {
        final c = _waiting.remove(message[1] as int);
        c?.complete(SearchAnswer(
          [for (final s in message[2] as List) List<int>.from(s as List)],
          List<String>.from(message[3] as List),
          List<int>.from(message[4] as List),
        ));
      }
    }
  }

  Future<SearchAnswer> query(String raw) {
    final id = _next++;
    final c = Completer<SearchAnswer>();
    if (_disposed || _commands == null) {
      c.completeError(StateError('search worker stopped'));
      return c.future;
    }
    _waiting[id] = c;
    _commands!.send(['query', id, raw]);
    return c.future;
  }

  void dispose() {
    _disposed = true;
    _isolate?.kill(priority: Isolate.immediate);
    _port.close();
    for (final c in _waiting.values) {
      if (!c.isCompleted) c.completeError(StateError('search worker stopped'));
    }
    _waiting.clear();
  }
}

void _entry(SendPort toMain) {
  final inbox = ReceivePort();
  toMain.send(inbox.sendPort);
  List<List<String>> normalized = const [];
  List<SmartSearchIndex> indexes = const [];
  SendPort? reply;

  List<int> matches(int s, String query, String raw) {
    final tokens = searchTokens(query);
    final exact = <int>[];
    final list = normalized[s];
    for (var i = 0; i < list.length && exact.length < 30; i++) {
      if (searchTextMatches(list[i], tokens)) exact.add(i);
    }
    final seen = exact.toSet();
    final merged = [...exact];
    for (final hit in indexes[s].search(raw, limit: 40)) {
      final i = int.parse(hit.doc.id);
      if (seen.add(i)) merged.add(i);
      if (merged.length >= 40) break;
    }
    return merged;
  }

  inbox.listen((message) {
    final m = message as List;
    if (m[0] == 'build') {
      reply = m[1] as SendPort;
      final sources = [for (final s in m[2] as List) List<String>.from(s as List)];
      final displays = [for (final s in m[3] as List) List<String>.from(s as List)];
      normalized = [
        for (final list in sources) [for (final t in list) normalizeSearchText(t)],
      ];
      indexes = [
        for (final list in displays)
          SmartSearchIndex([for (var i = 0; i < list.length; i++) SearchDoc(id: '$i', text: list[i])]),
      ];
      reply!.send(['built']);
    } else if (m[0] == 'query') {
      final id = m[1] as int;
      final raw = m[2] as String;
      final query = normalizeSearchText(raw);
      if (query.isEmpty || indexes.isEmpty) {
        reply!.send(['answer', id, [for (var i = 0; i < indexes.length; i++) <int>[]], <String>[], <int>[]]);
        return;
      }
      final sections = [for (var s = 0; s < indexes.length; s++) matches(s, query, raw)];
      final total = sections.fold<int>(0, (a, b) => a + b.length);
      var suggestions = <String>[];
      var near = <int>[];
      if (total < 6) {
        final all = <String>[
          ...indexes[0].suggestions(raw, max: 4),
          if (indexes.length > 1) ...indexes[1].suggestions(raw, max: 3),
        ];
        suggestions = all.toSet().take(5).toList();
      }
      if (sections[0].length < 2) {
        final shown = sections[0].toSet();
        near = [
          for (final hit in indexes[0].nearestDocs(raw, limit: 5, minScore: total == 0 ? .12 : .25))
            if (!shown.contains(int.parse(hit.doc.id))) int.parse(hit.doc.id),
        ];
      }
      reply!.send(['answer', id, sections, suggestions, near]);
    }
  });
}
