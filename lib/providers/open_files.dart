part of 'providers.dart';

/// Plays a file opened from another app: the library's song when it is one,
/// and otherwise the file by itself. The queue is kept.
final playOpenedFileProvider = Provider((ref) {
  return (OpenedFile file) async {
    final isar = ref.read(isarProvider).requireValue;
    final song = await _librarySong(isar, file) ??
        externalSong(file.uri, name: file.name);
    await ref.read(playbackControllerProvider.notifier).addAndPlay(song);
  };
});

Future<Song?> _librarySong(Isar isar, OpenedFile file) async {
  final path = file.path;
  if (path != null) {
    final song = await isar.songs.filter().filePathEqualTo(path).findFirst();
    if (song != null) return song;
  }

  // Many apps do not say where a file is, so match its name and size.
  final size = file.size;
  if (size == null || file.name == null) return null;
  final sameSize = await isar.songs.filter().sizeEqualTo(size).findAll();
  return sameSize
      .where((song) => song.filePath.split('/').last == file.name)
      .firstOrNull;
}
