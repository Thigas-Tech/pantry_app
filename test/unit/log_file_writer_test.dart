/// Unit tests for the rotating log file writer: JSON-lines format, rotation
/// caps and flush.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_app/services/log_file_writer.dart';
import 'package:pantry_app/utils/logger.dart';

LogEntry _entry(String message) => LogEntry(
  timestamp: DateTime(2026, 1, 1, 12),
  level: LogLevel.info,
  tag: 'test',
  message: message,
);

Map<String, dynamic> _decode(String line) =>
    jsonDecode(line) as Map<String, dynamic>;

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('pantry_log_test');
  });

  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('writes entries as JSON lines and flush drains the queue', () async {
    final writer = LogFileWriter(logsDirectory: dir);
    addTearDown(writer.dispose);
    writer
      ..write(_entry('first'))
      ..write(_entry('second'))
      ..write(_entry('third'));
    await writer.flush();

    final file = File('${dir.path}/${LogFileWriter.fileName}');
    final lines = file.readAsLinesSync();
    expect(lines, hasLength(3));
    final decoded = _decode(lines.first);
    expect(decoded['message'], 'first');
    expect(decoded['level'], 'info');
    expect(decoded['tag'], 'test');
  });

  test('rotates the active file when it exceeds maxFileBytes', () async {
    final writer = LogFileWriter(logsDirectory: dir, maxFileBytes: 200);
    addTearDown(writer.dispose);
    // Each line is well over 50 bytes, so a handful of writes triggers
    // several rotations.
    for (var i = 0; i < 12; i++) {
      writer.write(_entry('message number $i with some padding padding'));
    }
    await writer.flush();

    final active = File('${dir.path}/${LogFileWriter.fileName}');
    final first = File('${dir.path}/${LogFileWriter.fileName}.1');
    final second = File('${dir.path}/${LogFileWriter.fileName}.2');
    final third = File('${dir.path}/${LogFileWriter.fileName}.3');
    expect(active.existsSync(), isTrue);
    expect(active.lengthSync(), lessThan(400));
    expect(first.existsSync(), isTrue);
    expect(second.existsSync(), isTrue);
    // Only maxRotations (2) backups are kept; the oldest is deleted.
    expect(third.existsSync(), isFalse);
  });

  test('readTail returns only the last N lines, oldest first', () async {
    final writer = LogFileWriter(logsDirectory: dir);
    addTearDown(writer.dispose);
    for (var i = 0; i < 10; i++) {
      writer.write(_entry('line-$i'));
    }
    await writer.flush();

    final tail = await writer.readTail(3);
    expect(tail, hasLength(3));
    expect(_decode(tail.first)['message'], 'line-7');
    expect(_decode(tail.last)['message'], 'line-9');
  });

  test('readTail on a missing file returns an empty list', () async {
    final writer = LogFileWriter(logsDirectory: dir);
    addTearDown(writer.dispose);
    expect(await writer.readTail(10), isEmpty);
  });

  test('write after dispose is ignored', () async {
    final writer = LogFileWriter(logsDirectory: dir);
    await writer.dispose();
    writer.write(_entry('dropped'));
    await writer.flush();
    expect(File('${dir.path}/${LogFileWriter.fileName}').existsSync(), isFalse);
  });
}
