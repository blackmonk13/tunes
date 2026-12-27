import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tunes/components/audio_progress_bar.dart';
import 'package:tunes/components/now_playing_view.dart';
import 'package:tunes/components/player_btns.dart';
import 'package:tunes/providers/providers.dart';
import 'package:tunes/utils/extensions.dart';

class PlayerControls extends StatelessWidget {
  const PlayerControls({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const PlayerProgressBar(),

        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            RepeatBtn(),
            ShuffleBtn(),
          ],
        ),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            PreviousBtn(
              alwaysShow: true,
            ),
            PlayPauseBtn(
              size: 72.0,
            ),
            NextBtn(
              alwaysShow: true,
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              onPressed: () {},
              icon: const Icon(FluentIcons.speaker_2_24_regular),
            ),
            const NowPlayingBtn(),
          ],
        ),
        // Spacer(),
      ],
    );
  }
}

/// The progress bar and times, with the round play button beside them.
class PlayerProgressBar extends ConsumerWidget {
  const PlayerProgressBar({
    super.key,
    this.color,
    this.onColor,
  });
  final Color? color;

  /// The colour of the icon on the play button, which is filled with [color].
  final Color? onColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(audioPlayerProvider);
    final asyncPosition = ref.watch(playerPositionProvider);
    final textTheme = context.textTheme.labelMedium;
    final progressColor = color ?? context.colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
      child: AudioProgressBar(
        trackHeight: 5.0,
        enabledThumbRadius: 9.0,
        activeTrackColor: progressColor.withOpacity(.4),
        inactiveTrackColor: progressColor.withOpacity(.3),
        thumbColor: progressColor,
        progress: asyncPosition.when(
          data: (data) => data,
          error: (error, stackTrace) => Duration.zero,
          loading: () => Duration.zero,
        ),
        total: player.duration ?? Duration.zero,
        onSeek: (value) async {
          await player.seek(value);
        },
        builder: (slider, progress, total) {
          return Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 40.0, child: slider),
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Text.rich(
                        TextSpan(
                          style: textTheme?.copyWith(
                            color: progressColor.withOpacity(.8),
                          ),
                          children: [
                            TextSpan(
                              text: progress,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: progressColor,
                              ),
                            ),
                            const TextSpan(text: "  /  "),
                            TextSpan(text: total),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16.0),
              Material(
                color: progressColor,
                shape: const CircleBorder(),
                child: SizedBox.square(
                  dimension: 80.0,
                  child: Center(
                    child: PlayPauseBtn(
                      size: 36.0,
                      playIcon: FluentIcons.play_24_filled,
                      pauseIcon: FluentIcons.pause_24_filled,
                      color: onColor ?? context.colorScheme.surface,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
