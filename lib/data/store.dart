import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'game_record.dart';

/// Where the app data is written.
abstract class GameStore {
  Future<void> write(String contents);
}

/// Keeps the data in memory, for tests.
class MemoryStore implements GameStore {
  String? contents;

  @override
  Future<void> write(String contents) async => this.contents = contents;
}

/// Keeps the data in one JSON file. Writes run one after another and replace
/// the file in one step, so closing the app cannot leave half a file.
class FileStore implements GameStore {
  FileStore(this.file);

  final File file;
  Future<void> _last = Future.value();

  static Future<FileStore> open() async {
    final dir = await getApplicationSupportDirectory();
    return FileStore(File('${dir.path}/games.json'));
  }

  /// Reads the saved data. A file that cannot be fully read is copied aside
  /// before anything overwrites it.
  Future<AppData> load() async {
    if (!await file.exists()) return const AppData();
    var broken = false;
    var data = const AppData();
    try {
      data = AppData.fromJson(
        jsonDecode(await file.readAsString()),
        onBroken: () => broken = true,
      );
    } on FormatException {
      broken = true;
    } on FileSystemException {
      // Also thrown for bytes that are not UTF-8.
      broken = true;
    }
    if (broken) {
      try {
        await file.copy('${file.path}.broken');
      } on FileSystemException {
        // The app must still start when the copy cannot be made.
      }
    }
    return data;
  }

  @override
  Future<void> write(String contents) {
    final next = _last.catchError((Object _) {}).then((_) async {
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(contents, flush: true);
      await temp.rename(file.path);
    });
    _last = next;
    return next;
  }
}
