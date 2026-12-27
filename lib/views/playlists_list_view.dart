import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tunes/components/common/error_view.dart';
import 'package:tunes/components/dialog_title.dart';
import 'package:tunes/components/song_artwork.dart';
import 'package:tunes/components/song_list_tile.dart';
import 'package:tunes/models/smart_rules.dart';
import 'package:tunes/pages/smart_playlist.dart';
import 'package:tunes/pages/smart_playlist_editor.dart';
import 'package:tunes/providers/providers.dart';
import 'package:tunes/utils/extensions.dart';
import 'package:tunes/utils/media_query.dart';
import 'package:tunes/utils/constants.dart';
import 'package:tunes/utils/playlist_names.dart';
import 'package:tunes/utils/playlist_order.dart';
import 'package:tunes/utils/smart_playlists.dart';

/// One list of every playlist: a tile to make a new one, Favorites, the built-in smart playlists, then
/// the user's own, smart and regular together.
class PlaylistsListView extends ConsumerWidget {
  const PlaylistsListView({
    super.key,
    this.onTap,
    this.onNew,
    this.searchQuery = "",
    this.picking = false,
  });
  final ValueChanged<Playlist>? onTap;
  final ValueChanged<Playlist>? onNew;
  final String searchQuery;

  /// Whether a playlist is being chosen to add songs to. Smart playlists fill
  /// themselves, so they are left out.
  final bool picking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncPlaylists = ref.watch(playlistsControllerProvider);
    final favorites = ref.watch(favoritesPlaylistProvider).valueOrNull;
    final definitions = picking
        ? const <SmartPlaylistDefinition>[]
        : ref.watch(smartPlaylistStoreProvider);

    return asyncPlaylists.when(
      data: (data) {
        final query = searchQuery.toLowerCase();
        bool matches(String name) => name.toLowerCase().contains(query);

        final own = <({String name, Widget tile})>[
          for (final playlist in data)
            if (playlist.name != favsPlaylistName &&
                matches(playlist.displayName))
              (
                name: playlist.displayName,
                tile: PlaylistListTile(playlist: playlist, onTap: onTap),
              ),
          for (final definition in definitions)
            if (matches(definition.name))
              (
                name: definition.name,
                tile: _CustomSmartPlaylistTile(definition: definition),
              ),
        ]..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );

        final tiles = <Widget>[
          if (searchQuery.isEmpty) _NewPlaylistTile(onTap: () => _new(context)),
          if (favorites != null && matches(favorites.displayName))
            PlaylistListTile(playlist: favorites, onTap: onTap),
          if (!picking)
            for (final kind in SmartPlaylistKind.values)
              if (matches(kind.title)) _SmartPlaylistTile(kind: kind),
          for (final entry in own) entry.tile,
        ];

        if (tiles.isEmpty) {
          return Center(
            child: Text(
              "No playlists found",
              style: context.textTheme.bodyLarge?.copyWith(
                color: context.colorScheme.outline,
              ),
            ),
          );
        }

        return ListView.builder(
          itemCount: tiles.length,
          itemBuilder: (context, index) => tiles[index],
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
  }

  /// Asks which kind of playlist to make, then makes it.
  Future<void> _new(BuildContext context) async {
    var smart = false;
    if (!picking) {
      final chosen = await showDialog<bool>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('New playlist'),
          children: [
            ListTile(
              leading: const Icon(FluentIcons.music_note_2_24_regular),
              title: const Text('Playlist'),
              subtitle: const Text('Add the songs yourself'),
              onTap: () => Navigator.of(context).pop(false),
            ),
            ListTile(
              leading: const Icon(FluentIcons.filter_24_regular),
              title: const Text('Smart playlist'),
              subtitle: const Text('Fill it from rules'),
              onTap: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      );
      if (chosen == null || !context.mounted) return;
      smart = chosen;
    }

    if (smart) {
      await Navigator.of(context).push(
        routeTo(page: const SmartPlaylistEditorPage()),
      );
      return;
    }

    final playlist = await showDialog<Playlist>(
      context: context,
      builder: (context) => const NewPlaylistdialog(),
    );
    if (playlist != null) onNew?.call(playlist);
  }
}

String _songCount(int count) => count == 1 ? '1 song' : '$count songs';

/// The square in front of a playlist that has no covers of its own.
class _PlaylistIcon extends StatelessWidget {
  const _PlaylistIcon(this.icon, {this.outlined = false});

  final IconData icon;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: outlined ? null : context.colorScheme.primaryContainer,
        border: outlined
            ? Border.all(color: context.colorScheme.outlineVariant)
            : null,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Icon(
        icon,
        color: outlined
            ? context.colorScheme.onSurface
            : context.colorScheme.onPrimaryContainer,
      ),
    );
  }
}

/// The row every playlist is shown as, whatever its kind.
class _PlaylistRow extends StatelessWidget {
  const _PlaylistRow({
    required this.leading,
    required this.title,
    required this.count,
    required this.onTap,
  });

  final Widget leading;
  final String title;

  /// Null while the songs are still being counted.
  final int? count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: leading,
      title: Text(title, overflow: TextOverflow.ellipsis, maxLines: 3),
      subtitle: Text(count == null ? '' : _songCount(count!)),
      trailing: const Icon(FluentIcons.chevron_right_20_regular),
    );
  }
}

class PlaylistListTile extends ConsumerWidget {
  const PlaylistListTile({
    super.key,
    required this.playlist,
    this.onTap,
  });

  final Playlist playlist;
  final ValueChanged<Playlist>? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _PlaylistRow(
      onTap: () => onTap?.call(playlist),
      leading: playlist.name == favsPlaylistName
          ? const _PlaylistIcon(FluentIcons.heart_24_filled)
          : PlaylistThumbnail(
              playlist: playlist,
              size: 50,
              hasBorder: true,
              borderRadius: BorderRadius.circular(20.0),
            ),
      title: playlist.displayName,
      count: playlist.songs.length,
    );
  }
}

class _SmartPlaylistTile extends ConsumerWidget {
  const _SmartPlaylistTile({required this.kind});

  final SmartPlaylistKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _PlaylistRow(
      leading: _PlaylistIcon(kind.icon),
      title: kind.title,
      count: ref.watch(smartPlaylistSongsProvider(kind)).valueOrNull?.length,
      onTap: () {
        Navigator.of(context).push(
          routeTo(page: SmartPlaylistPage(kind: kind)),
        );
      },
    );
  }
}

class _CustomSmartPlaylistTile extends ConsumerWidget {
  const _CustomSmartPlaylistTile({required this.definition});

  final SmartPlaylistDefinition definition;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(customSmartPlaylistSongsProvider(definition.id));

    return _PlaylistRow(
      leading: const _PlaylistIcon(FluentIcons.filter_24_regular),
      title: definition.name,
      count: songs.valueOrNull?.length,
      onTap: () {
        Navigator.of(context).push(
          routeTo(page: CustomSmartPlaylistPage(id: definition.id)),
        );
      },
    );
  }
}

class _NewPlaylistTile extends StatelessWidget {
  const _NewPlaylistTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: const _PlaylistIcon(FluentIcons.add_24_regular, outlined: true),
      title: const Text('New'),
    );
  }
}

class NewPlaylistdialog extends HookConsumerWidget {
  const NewPlaylistdialog({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formKey = useMemoized(() => GlobalKey<FormBuilderState>());
    return Dialog(
      backgroundColor: context.colorScheme.outlineVariant,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(
          Radius.circular(
            20.0,
          ),
        ),
        side: BorderSide(
          color: context.colorScheme.outline.withOpacity(.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: FormBuilder(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DialogTitle(
                title: "Create a New Playlist",
              ),
              const Divider(),
              FormBuilderTextField(
                name: 'name',
                keyboardType: TextInputType.name,
                validator: FormBuilderValidators.compose(
                  [
                    FormBuilderValidators.required(),
                    (value) {
                      if (value == null) {
                        return "Must be a valid name";
                      }

                      if (value.isEmpty) {
                        return "Name should not be empty";
                      }

                      return null;
                    }
                  ],
                ),
                decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 6.0,
                      horizontal: 24.0,
                    ),
                    filled: true,
                    fillColor: context.colorScheme.outline.withOpacity(.5),
                    border: OutlineInputBorder(
                      borderSide: BorderSide.none,
                      borderRadius: BorderRadius.circular(30.0),
                    ),
                    // label: const Text("Name"),
                    hintText: "Name"),
              ),
              const Divider(),
              MaterialButton(
                color: context.colorScheme.primary,
                textColor: context.colorScheme.onPrimary,
                minWidth: context.screenWidth,
                onPressed: () async {
                  if (!context.mounted) {
                    return;
                  }
                  // Validate and save the form values
                  final validated = formKey.currentState?.saveAndValidate();
                  if (validated != true) {
                    return;
                  }

                  final formMap = formKey.currentState?.value;

                  if (formMap == null) {
                    return;
                  }

                  final playlistName = formMap['name'];

                  if (playlistName == null) {
                    return;
                  }

                  final playlist = await ref
                      .read(playlistsControllerProvider.notifier)
                      .createPlaylist(
                        playlistName,
                      );

                  if (playlist == null) {
                    if (context.mounted) {
                      context.showErrorSnackBar(
                        message: "Error creating playlist $playlistName",
                      );
                      Navigator.of(context).maybePop();
                    }
                    return;
                  }

                  if (context.mounted) {
                    context.showSnackBar(
                      message: "Playlist $playlistName created",
                    );
                    Navigator.of(context).maybePop(playlist);
                  }
                },
                child: Text("Done"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlaylistThumbnail extends StatelessWidget {
  final Playlist playlist;
  final double size;
  final bool mini;
  final bool hasBorder;
  final BorderRadiusGeometry? borderRadius;
  final FilterQuality filterQuality;

  const PlaylistThumbnail({
    super.key,
    required this.playlist,
    this.size = 50.0,
    this.hasBorder = true,
    this.borderRadius,
    this.mini = true,
    this.filterQuality = FilterQuality.low,
  });

  @override
  Widget build(BuildContext context) {
    // Convert IsarLinks to List for easier manipulation
    final songsList = playlist.orderedSongs;

    // Filter songs with non-null thumbnails
    final songsWithThumbnails = songsList
        .where((song) =>
            (mini ? song.thumbnailMiniPath : song.thumbnailPath) != null)
        .toList();

    // If no songs have thumbnails, show single placeholder
    if (songsWithThumbnails.isEmpty) {
      return Thumbnail(
        width: size,
        height: size,
        hasBorder: hasBorder,
        borderRadius: borderRadius,
      );
    }

    // If we have songs with thumbnails but less than 4, pad with nulls
    final thumbnailPaths = songsWithThumbnails.length >= 4
        ? songsWithThumbnails
            .take(4)
            .map((s) => (mini ? s.thumbnailMiniPath : s.thumbnailPath)!)
            .toList()
        : [
            ...songsWithThumbnails
                .map((s) => (mini ? s.thumbnailMiniPath : s.thumbnailPath)!),
            ...List.filled(4 - songsWithThumbnails.length, null)
          ];

    // Calculate dimensions for grid items
    final gridItemSize = size / 2;

    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20.0),
        child: Container(
          decoration: hasBorder
              ? BoxDecoration(
                  border: Border.all(
                    color: context.colorScheme.outline,
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(20.0),
                )
              : null,
          child: GridView.count(
            crossAxisCount: 2,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            children: thumbnailPaths
                .map((path) => Thumbnail(
                      thumbnail: path,
                      width: gridItemSize,
                      height: gridItemSize,
                      hasBorder: false,
                      borderRadius: BorderRadius.zero,
                      filterQuality: filterQuality,
                    ))
                .toList(),
          ),
        ),
      ),
    );
  }
}
