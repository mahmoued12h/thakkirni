// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kBackupFormat = 'thakkirni-backup-v1';
const kRestoreSuffix = '.restore';

/// Turns the saved preferences into the backup's tagged form. Kept pure so the
/// type tags can be tested without a device: a wrong tag is what silently loses
/// a setting on restore.
Map<String, Object?> encodePrefs(Map<String, Object?> raw) {
  final values = <String, Object?>{};
  raw.forEach((key, v) {
    if (v is List<String>) {
      values[key] = {'t': 'list', 'v': v};
    } else if (v is String) {
      values[key] = {'t': 'str', 'v': v};
    } else if (v is int) {
      values[key] = {'t': 'int', 'v': v};
    } else if (v is double) {
      values[key] = {'t': 'dbl', 'v': v};
    } else if (v is bool) {
      values[key] = {'t': 'bool', 'v': v};
    }
  });
  return values;
}

/// Reads one tagged preference back. Returns null when the tag is unknown.
Object? decodePref(String tag, Object? value) {
  switch (tag) {
    case 'list':
      return (value as List).cast<String>();
    case 'str':
      return value as String;
    case 'int':
      return value as int;
    case 'dbl':
      return (value as num).toDouble();
    case 'bool':
      return value as bool;
  }
  return null;
}

/// Builds the backup JSON: all saved settings plus the local database file.
/// Everything stays on the device until the user shares the file themselves.
Future<File> createBackupFile() async {
  final prefs = await SharedPreferences.getInstance();
  final values = encodePrefs({for (final k in prefs.getKeys()) k: prefs.get(k)});
  final docs = await getApplicationDocumentsDirectory();
  final db = File(p.join(docs.path, 'thakkirni.sqlite'));
  final data = <String, Object?>{
    'format': kBackupFormat,
    'created': DateTime.now().toIso8601String(),
    'prefs': values,
    'db': await db.exists() ? base64Encode(await db.readAsBytes()) : null,
  };
  final tmp = await getTemporaryDirectory();
  final d = DateTime.now();
  final name =
      'thakkirni-backup-${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}.json';
  final file = File(p.join(tmp.path, name));
  await file.writeAsString(jsonEncode(data));
  return file;
}

/// Restores settings now and stages the database to replace the live file the
/// next time the app opens (the database cannot be swapped while it is open).
Future<void> restoreFromFile(File file) async {
  final data = jsonDecode(await file.readAsString());
  if (data is! Map || data['format'] != kBackupFormat) {
    throw const FormatException('not a Thakkirni backup');
  }
  final prefs = await SharedPreferences.getInstance();
  final values = (data['prefs'] as Map).cast<String, dynamic>();
  for (final e in values.entries) {
    final m = (e.value as Map).cast<String, dynamic>();
    final tag = m['t'];
    final v = decodePref(tag as String, m['v']);
    if (v == null) continue;
    if (v is List<String>) {
      await prefs.setStringList(e.key, v);
    } else if (v is String) {
      await prefs.setString(e.key, v);
    } else if (v is int) {
      await prefs.setInt(e.key, v);
    } else if (v is double) {
      await prefs.setDouble(e.key, v);
    } else if (v is bool) {
      await prefs.setBool(e.key, v);
    }
  }
  final db = data['db'];
  if (db is String) {
    final docs = await getApplicationDocumentsDirectory();
    await File(p.join(docs.path, 'thakkirni.sqlite$kRestoreSuffix')).writeAsBytes(base64Decode(db));
  }
}

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _busy = false;

  void _msg(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final file = await createBackupFile();
      await Share.shareXFiles([XFile(file.path)], text: 'نسخة احتياطية من تطبيق ذكّرني');
    } catch (_) {
      _msg('تعذّر إنشاء النسخة الاحتياطية.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _import() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('استعادة نسخة احتياطية؟'),
          content: const Text('ستحلّ بيانات النسخة محل بياناتك الحالية (الإعدادات والتسبيح والعلامات). أنشئ نسخة جديدة أولًا إن لم تكن متأكدًا.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('استعادة')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.any, allowMultiple: false, withData: false);
      final path = result?.files.single.path;
      if (path != null) {
        await restoreFromFile(File(path));
        _msg('تمت الاستعادة. أغلق التطبيق تمامًا ثم افتحه من جديد لتظهر كل البيانات.');
      }
    } catch (_) {
      _msg('هذا الملف ليس نسخة احتياطية صالحة من ذكّرني.');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('نسخ احتياطي واستعادة')),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              'تُحفظ بياناتك على جهازك فقط. هنا تصنع ملفًّا واحدًا بإعداداتك وسجل التسبيح والعلامات والصلوات، وتحتفظ به أو ترسله لنفسك، ثم تستعيده على أي جهاز.',
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.7),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _busy ? null : _export,
              icon: const Icon(Icons.upload_file_rounded),
              label: const Text('إنشاء نسخة احتياطية ومشاركتها'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : _import,
              icon: const Icon(Icons.download_rounded),
              label: const Text('استعادة من ملف'),
            ),
            const SizedBox(height: 18),
            Text(
              'التلاوات المحمّلة لا تُضمَّن في الملف (تُنزَّل من جديد من شاشة التلاوات).',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
