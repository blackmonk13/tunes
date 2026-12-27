import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:tunes/components/add_to_playlist_dialog.dart';
import 'package:tunes/components/common/error_view.dart';
import 'package:tunes/components/fast_scroll.dart';
import 'package:tunes/components/options_view.dart';
import 'package:tunes/components/selection_bar.dart';
import 'package:tunes/components/song_labels_sheet.dart';
import 'package:tunes/pages/song_info.dart';
import 'package:tunes/providers/providers.dart';
import 'package:tunes/utils/extensions.dart';

import 'package:tunes/components/song_list_tile.dart';

import 'package:tunes/components/sort_order_view.dart';
import 'package:tunes/utils/media_query.dart';
import 'package:tunes/utils/playlist_names.dart';
import 'package:tunes/views/playlists_list_view.dart';

class SongsList extends ConsumerWidget {
  const SongsList({
    super.key,
    this.queryType = SongQueryType.all,
    this.query,
    this.searchQuery,
    this.withHeader = true,
    this.scrollController,
    this.onTap,
    this.onLongPress,
    this.onDoubleTap,
    this.trailing,
    this.onDismiss,
    this.indices = const [],
  });
  final SongQueryType queryType;
  final String? query;
  final String? searchQuery;
  final bool withHeader;
  final ScrollController? scrollController;
  final void Function(Song song)? onTap;
  final void Function(Song song)? onLongPress;
  final void Function(Song song)? onDoubleTap;
  final Widget Function(Song song)? trailing;
  final void Function(
    Song song,
    List<Song> songs,
    DismissDirection direction,
  )? onDismiss;
  final List<int> indices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songsSortOrder = ref.watch(songsSortOrderProvider(queryType));
    final songsCountAsyncValue = ref.watch(songsCountProvider(
      query: query,
      searchQuery: searchQuery,
      queryType: queryType,
      indices: indices,
    ));

    if (!withHeader) {
      return SongsListView(
        query: query,
        searchQuery: searchQuery,
        queryType: queryType,
        indices: indices,
        scrollController: scrollController,
        onTap: onTap,
        onLongPress: onLongPress,
        onDoubleTap: onDoubleTap,
        trailing: trailing,
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 16.0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // PlayAllBtn(
              //   songs: songs,
              // ),
              Text(
                (() {
                  final songCount = songsCountAsyncValue.valueOrNull;

                  if (songCount == 1) {
                    return "$songCount song";
                  }
                  return "${songCount ?? 0} songs";
                })(),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: (() {
                  final textTheme = context.textTheme.labelSmall;
                  return textTheme?.copyWith(
                    color: textTheme.color?.withOpacity(.7),
                  );
                })(),
              ),
              TextButton.icon(
                onPressed: () async {
                  await showModalBottomSheet<void>(
                    context: context,
                    backgroundColor: context.colorScheme.outlineVariant,
                    showDragHandle: true,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(20.0),
                      ),
                    ),
                    builder: (BuildContext context) {
                      return SortOrderView(
                        queryType: queryType,
                      );
                    },
                  );
                },
                icon: Icon(
                  (() {
                    switch (songsSortOrder.orderType) {
                      case Sort.asc:
                        return FluentIcons.text_sort_ascending_24_regular;
                      case Sort.desc:
                        return FluentIcons.text_sort_descending_24_regular;

                      default:
                        return FluentIcons.text_sort_descending_24_regular;
                    }
                  })(),
                  size: 18.0,
                  color: context.iconTheme.color,
                ),
                label: Text(
                  "Sort",
                  style: context.textTheme.labelSmall,
                ),
              ),
            ],
          ),
        ),
        const Divider(
          height: 1.5,
        ),
        Expanded(
          child: SongsListView(
            query: query,
            searchQuery: searchQuery,
            queryType: queryType,
            indices: indices,
            scrollController: scrollController,
            onTap: onTap,
            onLongPress: onLongPress,
            onDoubleTap: onDoubleTap,
            trailing: trailing,
          ),
        ),
      ],
    );
  }
}

class SongsListView extends HookConsumerWidget {
  const SongsListView({
    super.key,
    this.onTap,
    this.onLongPress,
    this.onDoubleTap,
    this.scrollController,
    this.trailing,
    this.queryType = SongQueryType.all,
    this.query,
    this.searchQuery,
    this.indices = const [],
  });

  final ScrollController? scrollController;
  final SongQueryType queryType;
  final String? query;
  final String? searchQuery;
  final List<int> indices;
  final void Function(Song song)? onTap;
  final void Function(Song song)? onLongPress;
  final void Function(Song song)? onDoubleTap;
  final Widget Function(Song song)? trailing;

  static const pageSize = 100;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songsCountAsyncValue = ref.watch(songsCountProvider(
      query: query,
      searchQuery: searchQuery,
      queryType: queryType,
      indices: indices,
    ));

    // The selected songs by id, in the order they were picked.
    final selected = useState<Map<int, Song>>({});
    final selecting = selected.value.isNotEmpty;

    void toggle(Song song) {
      final next = {...selected.value};
      if (next.remove(song.id) == null) next[song.id] = song;
      selected.value = next;
    }

    void clear() => selected.value = {};

    Future<void> queue({required bool next}) async {
      final songs = selected.value.values.toList();
      final controller = ref.read(playbackControllerProvider.notifier);
      final idle = ref.read(audioPlayerProvider).sequence.isEmpty;
      clear();
      if (idle) return controller.playSongs(songs);
      return next
          ? controller.insertMultipleSongsNext(songs)
          : controller.addMultipleToQueue(songs);
    }

    Future<void> addToPlaylist() async {
      final songs = selected.value.values.toList();
      final added = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (sheet) {
          Future<void> add(Playlist playlist) async {
            await ref
                .read(playlistsControllerProvider.notifier)
                .addAllToPlaylist(playlist, songs);
            if (sheet.mounted) {
              Navigator.of(sheet).pop(playlist.displayName);
            }
          }

          return PlaylistsListView(picking: true, onTap: add, onNew: add);
        },
      );
      if (added == null || !context.mounted) return;
      clear();
      context.showSnackBar(
        message: '${songs.length} '
            '${songs.length == 1 ? 'song' : 'songs'} added to $added',
      );
    }

    final list = songsCountAsyncValue.when(
      data: (itemCount) {
        if (itemCount == 0) {
          return Container(
            width: context.screenWidth,
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const Spacer(),
                Text(
                  "No songs",
                  style: context.textTheme.bodyLarge?.copyWith(
                    color: context.colorScheme.outline,
                  ),
                ),
                const Spacer(),
              ],
            ),
          );
        }

        final sort = ref.watch(songsSortOrderProvider(SongQueryType.all));
        return FastScroll(
          itemCount: itemCount,
          labelBuilder: sort.sortType != SongsSortType.title
              ? null
              : (index) => Consumer(
                    builder: (context, ref, _) {
                      final page = ref.watch(songsQueryProvider(
                        limit: pageSize,
                        offset: index ~/ pageSize * pageSize,
                        query: query,
                        searchQuery: searchQuery,
                        queryType: queryType,
                        indices: indices,
                      ));
                      final song =
                          page.valueOrNull?.elementAtOrNull(index % pageSize);
                      return Text(
                        song == null ? '' : sectionLetter(song.title),
                      );
                    },
                  ),
          builder: (controller) => ListView.builder(
            controller: controller,
            // Room for the fast scroll handle beside the rows' buttons.
            padding: const EdgeInsets.only(right: 8),
            // Every row is as tall as this one, so jumps are cheap.
            prototypeItem: SongListTile(
              song: Song(
                title: 'A',
                filePath: '',
                lastModified: 0,
                duration: 0,
                size: 0,
              ),
            ),
            itemCount: itemCount,
            itemBuilder: (BuildContext context, int index) {
              final page = index ~/ pageSize;
              final offset = page * pageSize;
              final indexInPage = index % pageSize;
              final songsQueryAsyncValue = ref.watch(songsQueryProvider(
                limit: pageSize,
                offset: offset,
                query: query,
                searchQuery: searchQuery,
                queryType: queryType,
                indices: indices,
              ));

              return songsQueryAsyncValue.when(
                data: (data) {
                  final song = data.elementAt(indexInPage);
                  return SongListTile(
                    song: song,
                    onTap: selecting ? toggle : onTap,
                    onDoubleTap: selecting ? null : onDoubleTap,
                    onLongPress: onLongPress ?? toggle,
                    color: selected.value.containsKey(song.id)
                        ? context.colorScheme.secondaryContainer
                        : Colors.transparent,
                    trailing: selecting
                        ? Icon(
                            selected.value.containsKey(song.id)
                                ? FluentIcons.checkmark_circle_24_filled
                                : FluentIcons.circle_24_regular,
                          )
                        : trailing?.call(song),
                  );
                },
                error: (error, stackTrace) {
                  return ListTile(
                    leading: const Icon(FluentIcons.warning_24_regular),
                    title: const Text("Error"),
                    subtitle: Text(error.toString()),
                  );
                },
                loading: () {
                  return const SongListTileLoading();
                },
              );
            },
          ),
        );
      },
      error: (error, stackTrace) {
        return AsyncErrorView(
          error: error,
          stackTrace: stackTrace,
        );
      },
      loading: () {
        return ListView.builder(
          itemCount: 10,
          itemBuilder: (BuildContext context, int index) {
            return const SongListTileLoading();
          },
        );
      },
    );

    // Back leaves the selection before it leaves the page.
    return PopScope(
      canPop: !selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) clear();
      },
      child: Column(
        children: [
          if (selecting)
            SelectionBar(
              count: selected.value.length,
              onClose: clear,
              onPlayNext: () => queue(next: true),
              onQueue: () => queue(next: false),
              onAddToPlaylist: addToPlaylist,
            ),
          Expanded(child: list),
        ],
      ),
    );
  }
}

class SongsView extends ConsumerWidget {
  final SongQueryType queryType;
  final String? query;
  final String? searchQuery;
  final ScrollController? scrollController;
  final void Function(
    Song song,
    DismissDirection direction,
  )? onDismiss;

  const SongsView({
    super.key,
    this.queryType = SongQueryType.all,
    this.query,
    this.searchQuery,
    this.scrollController,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SongsList(
      query: query,
      queryType: queryType,
      searchQuery: searchQuery,
      scrollController: scrollController,
      onTap: (song) async {
        return ref.read(playbackControllerProvider.notifier).addAndPlay(song);
      },
      trailing: (song) {
        return IconButton(
          icon: const Icon(FluentIcons.more_vertical_24_regular),
          onPressed: () async {
            await showModalBottomSheet<void>(
              context: context,
              backgroundColor: context.colorScheme.outlineVariant,
              showDragHandle: true,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(20.0),
                ),
              ),
              builder: (context) {
                return SongTileOptions(
                  song: song,
                  query: query,
                  queryType: queryType,
                  searchQuery: searchQuery,
                );
              },
            );
          },
        );
      },
    );
  }
}

class SongTileOptions extends ConsumerWidget {
  const SongTileOptions({
    super.key,
    required this.song,
    this.queryType = SongQueryType.all,
    this.query,
    this.searchQuery,
    this.queue = true,
    this.indices = const [],
    this.songs,
  });
  final Song song;

  /// The songs "Queue All" and "Shuffle All" act on. When null they are
  /// queried from [queryType], [query] and [searchQuery] instead.
  final List<Song>? songs;
  final SongQueryType queryType;
  final String? query;
  final String? searchQuery;
  final List<int> indices;
  final bool queue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(audioPlayerProvider);
    return Padding(
      padding: const EdgeInsets.only(
        // top: 16.0,
        left: 8.0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (queue) ...[
            OptionsTile(
              trailing: false,
              onTap: () async {
                final sequence = player.sequence;

                if (sequence == null) {
                  await ref
                      .read(playbackControllerProvider.notifier)
                      .addAndPlay(song);
                  if (context.mounted) Navigator.of(context).maybePop();
                  return;
                }

                if (sequence.isEmpty) {
                  await ref
                      .read(playbackControllerProvider.notifier)
                      .addAndPlay(song);
                  if (context.mounted) Navigator.of(context).maybePop();
                  return;
                } else {
                  await ref
                      .read(playbackControllerProvider.notifier)
                      .insertSongNext(song);
                  if (context.mounted) Navigator.of(context).maybePop();
                  return;
                }
              },
              leading: FluentIcons.arrow_next_24_regular,
              title: "Play Next",
            ),
            OptionsTile(
              trailing: false,
              onTap: () async {
                final sequence = player.sequence;

                if (sequence == null) {
                  await ref
                      .read(playbackControllerProvider.notifier)
                      .addAndPlay(song);
                  if (context.mounted) Navigator.of(context).maybePop();
                  return;
                }

                if (sequence.isEmpty) {
                  await ref
                      .read(playbackControllerProvider.notifier)
                      .addAndPlay(song);
                  if (context.mounted) Navigator.of(context).maybePop();
                  return;
                } else {
                  await ref
                      .read(playbackControllerProvider.notifier)
                      .addToQueue(song);
                  if (context.mounted) Navigator.of(context).maybePop();
                  return;
                }
              },
              leading: FluentIcons.reading_list_add_24_regular,
              title: "Queue",
            ),
            OptionsTile(
              trailing: false,
              onTap: () async {
                final List<Song> songs = this.songs ??
                    await ref.read(songsQueryProvider(
                      query: query,
                      queryType: queryType,
                      searchQuery: searchQuery,
                      indices: indices,
                    ).future);

                final sequence = player.sequence;

                if (sequence == null) {
                  await ref
                      .read(playbackControllerProvider.notifier)
                      .addMultipleAndPlay(songs, startWith: song);
                  if (context.mounted) Navigator.of(context).maybePop();
                  return;
                }

                if (sequence.isEmpty) {
                  await ref
                      .read(playbackControllerProvider.notifier)
                      .addMultipleAndPlay(songs, startWith: song);
                  if (context.mounted) Navigator.of(context).maybePop();
                  return;
                } else {
                  await ref
                      .read(playbackControllerProvider.notifier)
                      .addMultipleToQueue(songs);
                  if (context.mounted) Navigator.of(context).maybePop();
                  return;
                }
              },
              leading: FluentIcons.receipt_play_24_regular,
              title: "Queue All",
            ),
            OptionsTile(
              trailing: false,
              onTap: () async {
                final List<Song> songs = this.songs ??
                    await ref.read(songsQueryProvider(
                      query: query,
                      queryType: queryType,
                      searchQuery: searchQuery,
                      indices: indices,
                    ).future);
                await ref
                    .read(playbackControllerProvider.notifier)
                    .replaceQueue(songs, startWith: song);
                if (context.mounted) Navigator.of(context).maybePop();
              },
              leading: FluentIcons.arrow_shuffle_24_regular,
              title: "Shuffle All",
            ),
          ],
          OptionsTile(
            onTap: () async {
              await showDialog(
                context: context,
                builder: (context) {
                  return AddToPlaylistDialog(
                    song: song,
                  );
                },
              );
            },
            leading: FluentIcons.receipt_add_24_regular,
            title: "Add to playlist",
          ),
          OptionsTile(
            onTap: () => showSongLabelsSheet(context, song),
            leading: FluentIcons.tag_24_regular,
            title: "Tags",
          ),
          OptionsTile(
            onTap: () {
              // Navigate to song info page
              Navigator.of(context).push(
                routeTo(
                  page: SongInfo(
                    song: song,
                  ),
                ),
              );
            },
            leading: FluentIcons.info_24_regular,
            title: "Song Info",
          ),
        ],
      ),
    );
  }
}

// class PlayAllBtn extends ConsumerWidget {
//   final List<SongModel> songs;
//   const PlayAllBtn({
//     super.key,
//     required this.songs,
//   });

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final nowPlayingController = ref.watch(nowPlayingControllerProvider);
//     return TextButton.icon(
//       onPressed: () async {
//         // await ref.read(nowPlayingControllerProvider.notifier).playAll(songs);
//       },
//       icon: SizedBox.square(
//         dimension: 32.0,
//         child: nowPlayingController.when(
//           data: (data) {
//             return _icon();
//           },
//           error: (error, stackTrace) {
//             return _icon();
//           },
//           loading: () {
//             return Stack(
//               alignment: Alignment.center,
//               children: [
//                 const Positioned.fill(
//                   child: Padding(
//                     padding: EdgeInsets.all(4.0),
//                     child: CircularProgressIndicator(
//                       strokeWidth: 2.0,
//                       strokeCap: StrokeCap.round,
//                     ),
//                   ),
//                 ),
//                 Positioned.fill(
//                   child: _icon(),
//                 ),
//               ],
//             );
//           },
//         ),
//       ),
//       label: Text(
//         "Play All",
//         style: context.textTheme.labelSmall,
//       ),
//     );
//   }

//   Widget _icon() {
//     return Builder(builder: (context) {
//       return Icon(
//         FluentIcons.play_circle_28_filled,
//         color: context.colorScheme.primary,
//       );
//     });
//   }
// }

class AddToPlaylistView extends ConsumerWidget {
  const AddToPlaylistView({
    super.key,
    required this.song,
  });
  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> onAddToPlaylist(Playlist value) async {
      final added =
          await ref.read(playlistsControllerProvider.notifier).addToPlaylist(
                value,
                song,
              );
      if (added) {
        if (context.mounted) {
          context.showSnackBar(
            message: "${song.title} has been added to ${value.name}",
          );
          Navigator.of(context).maybePop();
        }
        return;
      }
      if (context.mounted) {
        context.showErrorSnackBar(
          message: "${song.title} could not be added to ${value.name}",
        );
        Navigator.of(context).maybePop();
      }
    }

    return Column(
      children: [
        const Divider(
          height: 2.0,
        ),
        Expanded(
          child: PlaylistsListView(
            onTap: onAddToPlaylist,
            onNew: onAddToPlaylist,
            picking: true,
          ),
        ),
      ],
    );
  }
}
