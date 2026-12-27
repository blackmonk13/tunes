import 'package:isar/isar.dart';
import 'package:tunes/utils/media_query.dart';

/// Songs opened from other apps that are not in the library. They are kept only
/// while the app runs, under negative ids, which the database never gives out.
final _external = <String, Song>{};

/// Whether [song] is in the queue without being in the library, so it cannot be
/// favorited, labelled or added to a playlist.
bool isExternal(Song song) => song.id < 0;

/// The song standing for the file at [uri], the same one each time.
Song externalSong(String uri, {String? name}) {
  return _external.putIfAbsent(uri, () {
    final title =
        (name ?? uri).replaceFirst(RegExp(r'\.[A-Za-z0-9]{2,4}$'), '');
    return Song(
      title: title,
      filePath: uri,
      lastModified: 0,
      duration: 0,
      size: 0,
    )..id = -(_external.length + 1);
  });
}

/// The songs with [ids], in that order, from the library or from those opened
/// from other apps.
Future<List<Song?>> songsByIds(Isar isar, List<int> ids) async {
  final found = await isar.songs.getAll(ids);
  return [
    for (var i = 0; i < ids.length; i++)
      found[i] ?? _external.values.where((s) => s.id == ids[i]).firstOrNull,
  ];
}
