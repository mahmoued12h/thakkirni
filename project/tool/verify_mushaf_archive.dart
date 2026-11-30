import 'dart:io';

import 'package:crypto/crypto.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2 || !args[1].startsWith('--expected-sha256=')) {
    stderr.writeln(
      'Usage: dart run tool/verify_mushaf_archive.dart <archive-path> '
      '--expected-sha256=<64-hex-digest>',
    );
    exitCode = 64;
    return;
  }

  final file = File(args[0]);
  if (!await file.exists()) {
    stderr.writeln('Archive not found: ${file.path}');
    exitCode = 66;
    return;
  }

  final expected = args[1].substring('--expected-sha256='.length).toLowerCase();
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(expected)) {
    stderr.writeln('Expected SHA-256 must contain exactly 64 hexadecimal characters.');
    exitCode = 64;
    return;
  }

  final actual = (await sha256.bind(file.openRead()).first).toString();
  stdout.writeln('File: ${file.path}');
  stdout.writeln('Size: ${await file.length()} bytes');
  stdout.writeln('SHA-256: $actual');

  if (actual != expected) {
    stderr.writeln('FAIL: archive hash does not match the explicitly selected publisher hash.');
    exitCode = 1;
    return;
  }

  stdout.writeln('PASS: archive hash matches.');
}
