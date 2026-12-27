import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tunes/components/song_list_tile.dart';
import 'package:tunes/components/with_player.dart';
import 'package:tunes/providers/providers.dart';
import 'package:tunes/utils/constants.dart';
import 'package:tunes/utils/extensions.dart';
import 'package:tunes/utils/media_query.dart';
import 'package:tunes/utils/playlist_names.dart';
import 'package:tunes/utils/playlist_order.dart';
import 'package:tunes/views/playlists_list_view.dart';
import 'package:tunes/views/songs_list_view.dart';

class PlaylistInfoPage extends HookConsumerWidget {
  const PlaylistInfoPage({
    super.key,
    required this.playlist,
  });

  final Playlist playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = useState(playlist.displayName);
    final songs = useState(playlist.orderedSongs);

    Future<void> rename() async {
      final entered = await showDialog<String>(
        context: context,
        builder: (context) => _RenameDialog(name: playlist.name),
      );
      if (entered == null || entered == playlist.name) return;

      final renamed = await ref
          .read(playlistsControllerProvider.notifier)
          .renamePlaylist(playlist, entered);
      if (!context.mounted) return;
      if (renamed) {
        name.value = playlist.displayName;
      } else {
        context.showErrorSnackBar(
          message: 'A playlist called $entered already exists',
        );
      }
    }

    Future<void> delete() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Delete "${name.value}"?'),
          content: const Text('Only the playlist is deleted, not the songs.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      await ref
          .read(playlistsControllerProvider.notifier)
          .removePlaylist(playlist.id);
      if (context.mounted) Navigator.of(context).pop();
    }

    return Scaffold(
      body: WithPlayer(
        child: CustomScrollView(
          slivers: <Widget>[
            SliverAppBar(
              pinned: true,
              expandedHeight: context.screenHeight * 0.3,
              // Favorites is part of the app, so it stays as it is.
              actions: [
                if (playlist.name != favsPlaylistName)
                  PopupMenuButton<VoidCallback>(
                    onSelected: (action) => action(),
                    itemBuilder: (context) => [
                      PopupMenuItem(value: rename, child: const Text('Rename')),
                      PopupMenuItem(value: delete, child: const Text('Delete')),
                    ],
                  ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                title: Text(name.value),
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        context.colorScheme.surface,
                        context.colorScheme.surface.withOpacity(.0),
                      ],
                    ),
                  ),
                  child: PlaylistThumbnail(
                    playlist: playlist,
                    size: context.screenHeight * 0.3,
                    hasBorder: false,
                    mini: false,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),
            ),
            SliverFillRemaining(
              child: ReorderableListView.builder(
                padding: EdgeInsets.zero,
                buildDefaultDragHandles: false,
                onReorderItem: (from, to) async {
                  final moved = List.of(songs.value);
                  moved.insert(to, moved.removeAt(from));
                  songs.value = moved;
                  await ref
                      .read(playlistsControllerProvider.notifier)
                      .reorderPlaylist(playlist, moved);
                },
                itemCount: songs.value.length,
                itemBuilder: (BuildContext context, int index) {
                  final song = songs.value[index];
                  return Dismissible(
                    key: Key(song.filePath),
                    onDismissed: (direction) async {
                      final before = songs.value;
                      songs.value = [...before]..remove(song);
                      // Undo may be pressed after this page is closed.
                      final container = ProviderScope.containerOf(context);
                      context.showUndoSnackBar(
                        message: 'Removed ${song.title}',
                        onUndo: () async {
                          await container
                              .read(playlistsControllerProvider.notifier)
                              .restoreToPlaylist(playlist, song, before);
                          if (context.mounted) songs.value = before;
                        },
                      );
                      await ref
                          .read(playlistsControllerProvider.notifier)
                          .removeFromPlaylist(playlist, song);
                    },
                    child: SongListTile(
                      song: song,
                      onTap: (song) async {
                        return ref
                            .read(playbackControllerProvider.notifier)
                            .addAndPlay(song);
                      },
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(
                                FluentIcons.more_vertical_24_regular),
                            onPressed: () async {
                              await showModalBottomSheet<void>(
                                context: context,
                                backgroundColor:
                                    context.colorScheme.outlineVariant,
                                showDragHandle: true,
                                constraints: BoxConstraints(
                                  minWidth: context.shortestSide,
                                  maxWidth: context.shortestSide,
                                  minHeight: 350.0,
                                  maxHeight: 350.0,
                                ),
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(20.0),
                                  ),
                                ),
                                builder: (context) {
                                  return SongTileOptions(
                                    song: song,
                                    songs: songs.value,
                                  );
                                },
                              );
                            },
                          ),
                          ReorderableDragStartListener(
                            index: index,
                            child: const Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Icon(
                                FluentIcons.re_order_dots_vertical_24_regular,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for the new name of a playlist, and returns it.
class _RenameDialog extends HookWidget {
  const _RenameDialog({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController(text: name);

    void submit() {
      final entered = controller.text.trim();
      if (entered.isNotEmpty) Navigator.of(context).pop(entered);
    }

    return AlertDialog(
      title: const Text('Rename playlist'),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (_) => submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: submit, child: const Text('Rename')),
      ],
    );
  }
}
