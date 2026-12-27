part of 'providers.dart';

// @riverpod
// class PlaylistSortOrder extends _$PlaylistSortOrder {
//   @override
//   ({PlaylistSortType sortType, OrderType orderType}) build() {
//     return (
//       sortType: PlaylistSortType.DATE_ADDED,
//       orderType: OrderType.DESC_OR_GREATER,
//     );
//   }

//   void sort({PlaylistSortType? sortType, OrderType? orderType}) {
//     state = (
//       sortType: sortType ?? state.sortType,
//       orderType: orderType ?? state.orderType
//     );
//   }
// }

/// Drops a removed song from the saved order, so adding it again puts it last.
/// The playlist is read afresh, as the one in hand may hold an older order.
/// Call inside a write transaction.
Future<void> _forgetPlace(Isar isar, int playlistId, int songId) async {
  final stored = await isar.playlists.get(playlistId);
  if (stored == null || !stored.songOrder.contains(songId)) return;

  stored.songOrder = [...stored.songOrder]..remove(songId);
  await isar.playlists.put(stored);
}

@riverpod
class PlaylistsController extends _$PlaylistsController {
  @override
  FutureOr<List<Playlist>> build() {
    // final playlistSortOrder = ref.watch(playlistSortOrderProvider);
    return ref.watch(isarProvider).requireValue.playlists.where().findAll();
  }

  Future<Playlist?> createPlaylist(
    String name, {
    String? author,
    String? desc,
  }) async {
    final isar = ref.read(isarProvider).requireValue;

    final playlist = Playlist()..name = name;
    int? newId;
    await isar.writeTxn(() async {
      newId = await isar.playlists.put(playlist);
    });

    if (newId == null) {
      return null;
    }

    ref.invalidateSelf();
    final playlists = await future;
    if (playlists.isEmpty) {
      return null;
    }

    final index = playlists.indexWhere((element) {
      return element.name == name;
    });

    if (index == -1) {
      return null;
    }

    return playlists.elementAt(index);
  }

  /// Deletes the playlist. Its songs stay in the library.
  Future<bool> removePlaylist(int playlistId) async {
    final isar = ref.read(isarProvider).requireValue;

    final removed = await isar.writeTxn(() async {
      return isar.playlists.delete(playlistId);
    });

    ref.invalidateSelf();
    await future;
    return removed;
  }

  /// Renames [playlist], unless another playlist already has [name]. Names
  /// differ by more than letter case.
  Future<bool> renamePlaylist(Playlist playlist, String name) async {
    if (name == favsPlaylistName) return false;

    final isar = ref.read(isarProvider).requireValue;
    final renamed = await isar.writeTxn(() async {
      final other = await isar.playlists
          .filter()
          .nameEqualTo(name, caseSensitive: false)
          .findFirst();
      if (other != null && other.id != playlist.id) return false;

      playlist.name = name;
      await isar.playlists.put(playlist);
      return true;
    });

    if (renamed) {
      ref.invalidateSelf();
      await future;
    }
    return renamed;
  }

  /// Keeps [songs] in the order given.
  Future<void> reorderPlaylist(Playlist playlist, List<Song> songs) async {
    final isar = ref.read(isarProvider).requireValue;
    playlist.songOrder = [for (final song in songs) song.id];
    await isar.writeTxn(() => isar.playlists.put(playlist));
    ref.invalidateSelf();
    await future;
  }

  /// Adds [songs] in the order given. Those already in [playlist] stay where
  /// they are.
  Future<void> addAllToPlaylist(Playlist playlist, List<Song> songs) async {
    final isar = ref.read(isarProvider).requireValue;
    await playlist.songs.load();
    final added = [
      for (final song in songs)
        if (playlist.songs.add(song)) song,
    ];

    await isar.writeTxn(() async {
      await playlist.songs.save();
      final stored = await isar.playlists.get(playlist.id);
      if (stored == null) return;
      // Songs without a place come by id, so keep the order they were picked.
      await stored.songs.load();
      final ids = {for (final song in added) song.id};
      final before = inOrder(
        stored.songs.where((song) => !ids.contains(song.id)),
        stored.songOrder,
        (song) => song.id,
      );
      stored.songOrder = [for (final song in before) song.id, ...ids];
      playlist.songOrder = stored.songOrder;
      await isar.playlists.put(stored);
    });

    ref.invalidate(favoritesPlaylistProvider);
    ref.invalidateSelf();
    await future;
  }

  Future<bool> addToPlaylist(Playlist playlist, Song song) async {
    final isar = ref.read(isarProvider).requireValue;
    final added = playlist.songs.add(song);

    await isar.writeTxn(() async {
      await playlist.songs.save();
    });

    if (!added) {
      return false;
    }

    ref.invalidateSelf();
    await future;
    return added;
  }

  /// Puts back a song removed from [playlist], in the place it had in [songs].
  Future<void> restoreToPlaylist(
    Playlist playlist,
    Song song,
    List<Song> songs,
  ) async {
    final isar = ref.read(isarProvider).requireValue;
    playlist.songs.add(song);
    playlist.songOrder = [for (final entry in songs) entry.id];

    await isar.writeTxn(() async {
      await playlist.songs.save();
      await isar.playlists.put(playlist);
    });

    ref.invalidateSelf();
    await future;
  }

  Future<bool> removeFromPlaylist(Playlist playlist, Song song) async {

    final isar = ref.read(isarProvider).requireValue;
    final removed = playlist.songs.remove(song);
    playlist.songOrder = [...playlist.songOrder]..remove(song.id);

    await isar.writeTxn(() async {
      await playlist.songs.save();
      await _forgetPlace(isar, playlist.id, song.id);
    });

    if (!removed) {
      return false;
    }

    ref.invalidateSelf();
    await future;
    return removed;
  }
}

@riverpod
Stream<void> playlistsWatcher(PlaylistsWatcherRef ref) {
  final isar = ref.watch(isarProvider).requireValue;
  return isar.playlists.watchLazy(fireImmediately: true);
}

@riverpod
class FavoritesPlaylist extends _$FavoritesPlaylist {
  @override
  FutureOr<Playlist> build() async {
    ref.watch(playlistsWatcherProvider);
    final isar = ref.watch(isarProvider).requireValue;

    Playlist? favorites = await isar.playlists
        .where()
        .filter()
        .nameEqualTo(favsPlaylistName)
        .findFirst();
    if (favorites == null) {
      favorites = Playlist()..name = favsPlaylistName;
      await isar.writeTxn(() async {
        await isar.playlists.put(favorites!);
      });
    }

    return favorites;
  }

  Future<bool> toggleFavorite(Song song) async {
    final isar = ref.read(isarProvider).requireValue;
    final favlist = await future;

    bool toggled;
    if (favlist.songs.contains(song)) {
      toggled = favlist.songs.remove(song);
    } else {
      toggled = favlist.songs.add(song);
    }

    await isar.writeTxn(() async {
      await favlist.songs.save();
      if (!favlist.songs.contains(song)) {
        await _forgetPlace(isar, favlist.id, song.id);
      }
    });

    return toggled;
  }
}
