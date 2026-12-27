import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tunes/components/artwork_data_builder.dart';
import 'package:tunes/components/mini_player.dart';
import 'package:tunes/providers/providers.dart';
import 'package:tunes/utils/extensions.dart';
import 'package:tunes/utils/functions.dart';
import 'package:tunes/utils/media_query.dart' show Song;

import 'player_details_and_controls.dart';
import 'song_artwork.dart';

class PlayerView extends HookConsumerWidget {
  const PlayerView({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onVerticalDragEnd: (DragEndDetails details) {
        final primaryVelocity = details.primaryVelocity;

        if (primaryVelocity == null) {
          return;
        }

        double velocityThreshold = 500;

        if (primaryVelocity < -velocityThreshold) {
          // Swipe Up detected
          showPlayerView(context);
        }
      },
      onTap: () {
        showPlayerView(context);
      },
      child: const MiniPlayer(),
    );
  }

  showPlayerView(
    BuildContext context,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      // backgroundColor: Colors.transparent,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20.0),
          topRight: Radius.circular(20.0),
        ),
      ),
      builder: (context) {
        return const PlayerPage();
      },
    );
  }
}

/// The full player: the cover fading into its own main colour, with the
/// details and controls below it.
class PlayerPage extends ConsumerWidget {
  const PlayerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = ref.watch(currentSongInfoProvider).valueOrNull;

    return ThumbnailDataBuilder(
      thumbnail: song?.thumbnailPath,
      nullWidget: _PlayerLayout(song: song),
      builder: (image, palette) {
        return _PlayerLayout(
          song: song,
          fgColor: calculateFgColor(palette),
          bgColor: palette.dominantColor?.color,
        );
      },
    );
  }
}

class _PlayerLayout extends ConsumerWidget {
  const _PlayerLayout({required this.song, this.fgColor, this.bgColor});

  final Song? song;
  final Color? fgColor;
  final Color? bgColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = this.song;
    final background = bgColor ?? context.colorScheme.surface;
    final foreground = fgColor ?? context.colorScheme.onSurface;
    final artSize = context.shortestSide;

    /// Swiping left goes to the next song, and right to the one before.
    Future<void> swiped(DragEndDetails details) async {
      final velocity = details.primaryVelocity ?? 0;
      if (velocity.abs() < 300) return;

      final player = ref.read(audioPlayerProvider);
      await ref.read(queueRepeatsProvider.notifier).cancelCurrent();
      await (velocity < 0 ? player.seekToNext() : player.seekToPrevious());
    }

    // The progress bar takes the drags that start on it.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: swiped,
      child: ColoredBox(
        color: background,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              width: artSize,
              height: artSize,
              child: song == null
                  ? SongArtworkLoading(width: artSize, height: artSize)
                  : Hero(
                      tag: "player_img",
                      child: Thumbnail(
                        thumbnail: song.thumbnailPath,
                        width: artSize,
                        height: artSize,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
            ),
            // The bottom of the cover melts into the background, and the top is
            // shaded so the header stays readable on any picture.
            Positioned(
              top: 0,
              width: artSize,
              height: artSize,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, .25, .7, 1],
                    colors: [
                      background.withOpacity(.6),
                      background.withOpacity(0),
                      background.withOpacity(0),
                      background,
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: PlayerDetailsAndControls(
                song: song,
                fgColor: foreground,
                bgColor: background,
              ),
            ),
            Positioned(
              top: MediaQueryData.fromView(View.of(context)).padding.top + 8.0,
              left: 12.0,
              right: 12.0,
              child: PlayerHeader(song: song, color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}
