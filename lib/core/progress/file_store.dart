import 'dart:io';

/// The few file operations the save needs, so tests can swap in a fake.
abstract interface class FileStore {
  /// The file's text, or null when there is no such file.
  Future<String?> read(String name);

  Future<void> write(String name, String contents);

  /// Moves [from] over [to], replacing it.
  Future<void> rename(String from, String to);
}

/// Files in one directory on the device.
class DirectoryFileStore implements FileStore {
  DirectoryFileStore(this.directory);

  final Directory directory;

  File _file(String name) => File('${directory.path}/$name');

  @override
  Future<String?> read(String name) async {
    try {
      return await _file(name).readAsString();
    } on FileSystemException {
      return null;
    } on FormatException {
      // Not UTF-8: as unreadable as a missing file.
      return null;
    }
  }

  @override
  Future<void> write(String name, String contents) async {
    await directory.create(recursive: true);
    await _file(name).writeAsString(contents, flush: true);
  }

  @override
  Future<void> rename(String from, String to) async {
    await _file(from).rename(_file(to).path);
  }
}
