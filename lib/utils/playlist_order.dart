import 'package:tunes/utils/media_query.dart' show Playlist, Song;

/// [items] with those listed in [order] first, in that order, and the rest
/// after them as they came.
List<T> inOrder<T>(Iterable<T> items, List<int> order, int Function(T) idOf) {
  final left = {for (final item in items) idOf(item): item};
  return [
    for (final id in order)
      if (left.containsKey(id)) left.remove(id) as T,
    ...left.values,
  ];
}

extension OrderedPlaylist on Playlist {
  /// The songs in the order the playlist shows and queues them.
  List<Song> get orderedSongs => inOrder(songs, songOrder, (song) => song.id);
}
