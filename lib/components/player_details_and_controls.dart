import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:like_button/like_button.dart';
import 'package:tunes/components/add_to_playlist_dialog.dart';
import 'package:tunes/components/now_playing_view.dart';
import 'package:tunes/components/player_btns.dart';
import 'package:tunes/components/player_controls.dart';
import 'package:tunes/components/scrolling_text.dart';
import 'package:tunes/components/sleep_timer_dialog.dart';
import 'package:tunes/components/song_label_chips.dart';
import 'package:tunes/pages/album_info.dart';
import 'package:tunes/pages/artist_info.dart';
import 'package:tunes/pages/label_info.dart';
import 'package:tunes/pages/song_info.dart';
import 'package:tunes/providers/providers.dart';
import 'package:tunes/utils/extensions.dart';
import 'package:tunes/utils/external_songs.dart';
import 'package:tunes/utils/media_query.dart';
import 'package:tunes/views/songs_list_view.dart';

class PlayerDetailsAndControls extends ConsumerWidget {
  const PlayerDetailsAndControls({
    super.key,
    this.song,
    this.fgColor,
    this.bgColor,
  });
  final Song? song;
  final Color? fgColor;
  final Color? bgColor;

  /// Closes the full player sheet, then opens [page] on the app's navigator.
  void _openFromPlayer(BuildContext context, Widget page) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(routeTo(page: page));
  }

  Future<void> _showQueue(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colorScheme.outlineVariant,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (context) => const NowPlayingView(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artist = song?.artist.value;
    final album = song?.album.value;
    final year = album?.releaseYear;
    // A file opened from another app has nothing to show or edit in the library.
    final inLibrary = song != null && !isExternal(song!);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (song != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: inLibrary
                  ? () => _openFromPlayer(context, SongInfo(song: song!))
                  : null,
              child: ScrollingText(
                song?.title ?? "Unknown",
                fadeEnd: true,
                style: context.textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: fgColor,
                ),
              ),
            ),
          ),
          DetailsText(
            text: song?.artist.value?.name,
            style: context.textTheme.headlineSmall?.copyWith(
              color: fgColor,
            ),
            onTap: artist == null
                ? null
                : () => _openFromPlayer(
                      context,
                      ArtistInfoPage(artist: artist),
                    ),
          ),
          DetailsText(
            icon: FluentIcons.record_16_filled,
            text: [
              album?.title ?? "Unknown",
              if (year != null && year > 0) '$year',
            ].join('  ·  '),
            style: context.textTheme.titleSmall?.copyWith(
              color: fgColor?.withOpacity(.8),
              fontWeight: FontWeight.w700,
            ),
            onTap: album == null
                ? null
                : () => _openFromPlayer(
                      context,
                      AlbumInfoPage(album: album),
                    ),
          ),
          if (inLibrary)
            SongLabelChips(
              song: song!,
              fgColor: fgColor,
              onOpenLabel: (label) => _openFromPlayer(
                context,
                LabelInfoPage(label: label),
              ),
            ),
        ],
        PlayerProgressBar(
          color: fgColor,
          onColor: bgColor,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12.0,
              runSpacing: 12.0,
              children: [
                // The like button would otherwise take the whole row.
                if (inLibrary)
                  SizedBox.square(
                    dimension: 48.0,
                    child: FavoriteBtn(song: song, fgColor: fgColor),
                  ),
                ShuffleBtn(
                  filled: true,
                  builder: (icon, onTap) => _RoundBtn(
                    color: fgColor,
                    onTap: onTap,
                    child: icon,
                  ),
                ),
                RepeatBtn(
                  filled: true,
                  builder: (icon, onTap) => _RoundBtn(
                    color: fgColor,
                    onTap: onTap,
                    child: icon,
                  ),
                ),
                PreviousBtn(
                  alwaysShow: true,
                  builder: (icon, onTap) => _RoundBtn(
                    color: fgColor,
                    onTap: onTap,
                    child: icon,
                  ),
                ),
                NextBtn(
                  alwaysShow: true,
                  builder: (icon, onTap) => _RoundBtn(
                    color: fgColor,
                    onTap: onTap,
                    child: icon,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12.0),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12.0,
              runSpacing: 12.0,
              children: [
                Tooltip(
                  message: 'Song info',
                  child: _RoundBtn(
                    color: fgColor,
                    onTap: !inLibrary
                        ? null
                        : () => _openFromPlayer(context, SongInfo(song: song!)),
                    child: const Icon(FluentIcons.info_24_filled),
                  ),
                ),
                Tooltip(
                  message: 'Add to playlist',
                  child: _RoundBtn(
                    color: fgColor,
                    onTap: !inLibrary
                        ? null
                        : () => showDialog<void>(
                              context: context,
                              builder: (context) =>
                                  AddToPlaylistDialog(song: song!),
                            ),
                    child: const Icon(FluentIcons.receipt_add_24_filled),
                  ),
                ),
                Tooltip(
                  message: 'Now playing',
                  child: _RoundBtn(
                    color: fgColor,
                    onTap: () => _showQueue(context),
                    child: const Icon(FluentIcons.reading_list_24_filled),
                  ),
                ),
                Tooltip(
                  message: 'Sleep timer',
                  child: _RoundBtn(
                    color: fgColor,
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (context) => const SleepTimerDialog(),
                    ),
                    // Filled while a timer is set.
                    child: Icon(
                      ref.watch(sleepTimerProvider) == null
                          ? FluentIcons.timer_24_regular
                          : FluentIcons.timer_24_filled,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          height: context.screenHeight * .06,
        )
      ],
    );
  }
}

/// The bar over the cover: close the player, and the options for the song.
class PlayerHeader extends StatelessWidget {
  const PlayerHeader({super.key, required this.song, required this.color});

  final Song? song;
  final Color color;

  Future<void> _showOptions(BuildContext context, Song song) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.colorScheme.outlineVariant,
      showDragHandle: true,
      constraints: BoxConstraints(
        minWidth: context.shortestSide,
        maxWidth: context.shortestSide,
        minHeight: 350.0,
        maxHeight: 350.0,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
      ),
      builder: (context) => SongTileOptions(song: song, queue: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final song = this.song;

    return Row(
      children: [
        IconButton(
          tooltip: 'Close',
          color: color,
          icon: const Icon(FluentIcons.chevron_down_24_filled),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Text(
            'Now playing',
            textAlign: TextAlign.center,
            style: context.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        IconButton(
          tooltip: 'More options',
          icon: Icon(Icons.drag_handle_rounded, color: color),
          onPressed: song == null || isExternal(song)
              ? null
              : () => _showOptions(context, song),
        ),
      ],
    );
  }
}

/// A round, see-through button in the rows under the progress bar.
class _RoundBtn extends StatelessWidget {
  const _RoundBtn({
    required this.child,
    required this.onTap,
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final foreground = color ?? context.colorScheme.onSurface;

    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: CircleAvatar(
        radius: 24.0,
        backgroundColor: foreground.withOpacity(.18),
        foregroundColor:
            onTap == null ? foreground.withOpacity(.4) : foreground,
        child: child,
      ),
    );
  }
}

class DetailsText extends StatelessWidget {
  const DetailsText({
    super.key,
    this.text,
    this.style,
    this.onTap,
    this.icon,
  });
  final IconData? icon;
  final String? text;
  final TextStyle? style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Widget label = Text(
      text ?? "Unknown",
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    if (icon != null) {
      label = Row(
        children: [
          Icon(icon, size: 16.0, color: style?.color),
          const SizedBox(width: 8.0),
          Expanded(child: label),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16.0,
      ),
      child: onTap == null
          ? label
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(8.0),
              child: label,
            ),
    );
  }
}

class FavoriteBtn extends ConsumerWidget {
  const FavoriteBtn({
    super.key,
    this.song,
    this.fgColor,
  });
  final Song? song;
  final Color? fgColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foreground = fgColor ?? context.colorScheme.onSurface;
    final asyncPlaylist = ref.watch(favoritesPlaylistProvider);

    return asyncPlaylist.when(
      data: (data) {
        final songIsLiked = data.songs.contains(song);
        return LikeButton(
          size: 48,
          isLiked: songIsLiked,
          onTap: (isLiked) async {
            if (song == null) {
              return false;
            }

            final liked = await ref
                .read(
                  favoritesPlaylistProvider.notifier,
                )
                .toggleFavorite(
                  song!,
                );

            // if (liked) {
            //   ref.invalidate(songsControllerProvider(
            //     query: favsPlaylistName,
            //     queryType: SongQueryType.songsForPlaylist,
            //   ));
            // }

            return liked;
          },
          likeBuilder: (bool isLiked) {
            return CircleAvatar(
              radius: 24.0,
              backgroundColor: foreground.withOpacity(.18),
              foregroundColor: foreground,
              child: Icon(
                isLiked
                    ? FluentIcons.heart_24_filled
                    : FluentIcons.heart_24_regular,
              ),
            );
          },
        );
      },
      error: (error, stackTrace) {
        return const SizedBox.shrink();
      },
      loading: () {
        return const SizedBox.shrink();
      },
    );
  }
}
