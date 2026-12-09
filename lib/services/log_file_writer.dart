/// Rotating on-disk log file (JSON lines, size-capped with numbered backups)
/// fed by the structured logger; writes are queued and flushed on app lifecycle
/// pause.
/// The file never leaves the device unless the user attaches it to a feedback
/// report.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:pantry_app/utils/logger.dart';
import 'package:path_provider/path_provider.dart';

/// Writes structured log entries as JSON lines to a rotating log file.
///
/// The active file is `pantry_app.log` inside the app documents directory
/// (`logs/`); when it exceeds the configured size cap it is rotated to `.1`,
/// `.2`, … up to the configured number of backups, the oldest being deleted.
/// With the defaults (512 KB x 3 files) total disk usage stays under ~1.5 MB.
///
/// Writes are serialized through an internal queue so callers never block;
/// call [flush] (e.g. when the app is paused) to guarantee pending lines
/// reach the disk. The file never leaves the device on its own — it is only
/// attached to a feedback report when the user explicitly opts in.
class LogFileWriter {
  /// Creates a writer. [logsDirectory] and the rotation limits are injectable
  /// for tests.
  LogFileWriter({
    Directory? logsDirectory,
    int maxFileBytes = defaultMaxFileBytes,
    int maxRotations = defaultMaxRotations,
  }) : _logsDirectory = logsDirectory,
       _maxFileBytes = maxFileBytes,
       _maxRotations = maxRotations;

  /// Default cap per log file: 512 KB.
  static const int defaultMaxFileBytes = 512 * 1024;

  /// Default number of rotated backups kept.
  static const int defaultMaxRotations = 2;

  /// Base name of the active log file (backups append `.1`, `.2`, …).
  static const String fileName = 'pantry_app.log';

  final Directory? _logsDirectory;
  final int _maxFileBytes;
  final int _maxRotations;

  Future<void> _queue = Future<void>.value();
  bool _disposed = false;

  Future<Directory> _resolveDir() async =>
      _logsDirectory ??
      Directory('${(await getApplicationDocumentsDirectory()).path}/logs');

  /// Enqueues [entry] for writing. Never throws and never blocks the caller.
  void write(LogEntry entry) {
    if (_disposed) return;
    _queue = _queue.then((_) async {
      try {
        await _writeEntry(entry);
      } on Exception {
        // Logging must never crash the app; drop the line on I/O errors.
      }
    });
  }

  /// Waits until every queued line has been written to disk.
  Future<void> flush() async {
    await _queue;
  }

  Future<void> _writeEntry(LogEntry entry) async {
    final dir = await _resolveDir();
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final active = File('${dir.path}/$fileName');
    if (active.existsSync() && active.lengthSync() >= _maxFileBytes) {
      _rotate(dir);
    }
    // Sync I/O on purpose: writes are serialized by the internal queue and
    // the file is capped at 512 KB, so this never blocks the UI meaningfully.
    active.writeAsStringSync(
      '${jsonEncode(entry.toJson())}\n',
      mode: FileMode.append,
      flush: true,
    );
  }

  void _rotate(Directory dir) {
    final oldest = File('${dir.path}/$fileName.$_maxRotations');
    if (oldest.existsSync()) oldest.deleteSync();
    for (var i = _maxRotations - 1; i >= 1; i--) {
      final previous = File('${dir.path}/$fileName.$i');
      if (previous.existsSync()) {
        previous.renameSync('${dir.path}/$fileName.${i + 1}');
      }
    }
    final active = File('${dir.path}/$fileName');
    if (active.existsSync()) active.renameSync('${dir.path}/$fileName.1');
  }

  /// Returns the last [maxLines] lines of the active log file, oldest first.
  Future<List<String>> readTail(int maxLines) async {
    final dir = await _resolveDir();
    final active = File('${dir.path}/$fileName');
    if (!active.existsSync()) return const [];
    final lines = active.readAsLinesSync();
    if (lines.length <= maxLines) return lines;
    return lines.sublist(lines.length - maxLines);
  }

  /// Stops accepting new entries and drains the queue.
  Future<void> dispose() async {
    _disposed = true;
    await flush();
  }
}
