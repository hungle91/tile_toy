import 'dart:io';

import 'package:tile_toy/core/progress/file_store.dart';

/// Files in memory, with a log of every write and rename.
class FakeFileStore implements FileStore {
  final Map<String, String> files = {};
  final List<String> log = [];
  bool failWrites = false;

  @override
  Future<String?> read(String name) async => files[name];

  @override
  Future<void> write(String name, String contents) async {
    if (failWrites) throw const FileSystemException('disk full');
    log.add('write $name');
    files[name] = contents;
  }

  @override
  Future<void> rename(String from, String to) async {
    log.add('rename $from $to');
    files[to] = files.remove(from)!;
  }
}
