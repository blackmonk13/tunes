import 'dart:math' as math;

import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:tunes/components/common/error_view.dart';
import 'package:tunes/components/song_list_tile.dart';
import 'package:tunes/providers/providers.dart';
import 'package:tunes/utils/extensions.dart';

class NowPlayingBtn extends StatelessWidget {
  const NowPlayingBtn({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      disabledColor: context.colorScheme.outline.withOpacity(.5),
      onPressed: () async {
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: context.colorScheme.outlineVariant,
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(20.0),
            ),
            side: BorderSide(
              color: context.colorScheme.outline.withOpacity(.3),
            ),
          ),
          builder: (context) {
            return const NowPlayingView();
          },
        );
      },
      icon: const Icon(
        FluentIcons.reading_list_24_regular,
      ),
    );
  }
}

/// The height of one queue row. Rows have a fixed height so the offset of any
/// row is known without measuring it.
const _queueRowExtent = 80.0;

/// The scroll offset that puts the row at [position] in the middle of a
/// viewport of height [viewport], kept inside `0..maxScrollExtent`.
@visibleForTesting
double queueScrollOffset({
  required int position,
  required double rowExtent,
  required double viewport,
  required double maxScrollExtent,
}) {
  final centered = position * rowExtent - (viewport - rowExtent) / 2;
  return math.max(0.0, math.min(centered, maxScrollExtent));
}

/// The player's queue in playback order, with the song that is playing
/// highlighted, the songs already played dimmed, and the list kept scrolled to
/// the current song.
class NowPlayingView extends HookConsumerWidget {
  const NowPlayingView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncEntries = ref.watch(queueEntriesProvider);
    final repeats = ref.watch(queueRepeatsProvider);
    final sequence = ref.watch(audioPlayerProvider).sequence;
    final currentIndex = ref.watch(playerCurrentIndexProvider).valueOrNull;
    final scrollController = useScrollController();
    final hasScrolledToCurrent = useRef(false);

    // The order just dropped, shown until the player reports it.
    final dropped = useState<List<QueueEntry>?>(null);
    useEffect(() {
      dropped.value = null;
      return null;
    }, [asyncEntries.valueOrNull]);
    final entries =
        dropped.value ?? asyncEntries.valueOrNull ?? const <QueueEntry>[];
    final currentPosition = currentIndex == null
        ? -1
        : entries.indexWhere((entry) => entry.index == currentIndex);

    useEffect(() {
      if (currentPosition < 0) return null;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!scrollController.hasClients) return;

        final position = scrollController.position;
        final offset = queueScrollOffset(
          position: currentPosition,
          rowExtent: _queueRowExtent,
          viewport: position.viewportDimension,
          maxScrollExtent: position.maxScrollExtent,
        );

        // Open already scrolled to the current song, then glide when it changes.
        if (hasScrolledToCurrent.value) {
          scrollController.animateTo(
            offset,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        } else {
          scrollController.jumpTo(offset);
          hasScrolledToCurrent.value = true;
        }
      });
      return null;
    }, [currentPosition, entries.length]);

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                "Now Playing",
                style: context.textTheme.headlineSmall,
              ),
              const Spacer(),
              if (currentPosition >= 0)
                Text(
                  "${currentPosition + 1} of ${entries.length}",
                  style: context.textTheme.labelMedium,
                ),
            ],
          ),
          const Divider(
            height: 1.2,
          ),
          Expanded(
            child: asyncEntries.when(
              skipLoadingOnReload: true,
              data: (_) {
                if (entries.isEmpty) {
                  return const Center(child: Text("The queue is empty"));
                }

                return ReorderableListView.builder(
                  scrollController: scrollController,
                  // A long press on a song is taken, so rows have a handle.
                  buildDefaultDragHandles: false,
                  onReorderItem: (from, to) async {
                    final moved = List.of(entries);
                    moved.insert(to, moved.removeAt(from));
                    dropped.value = moved;
                    await ref
                        .read(playbackControllerProvider.notifier)
                        .moveQueueItem(from, to);
                  },
                  itemExtent: _queueRowExtent,
                  itemCount: entries.length,
                  itemBuilder: (context, position) {
                    final entry = entries[position];
                    final isCurrent = position == currentPosition;
                    final alreadyPlayed =
                        currentPosition >= 0 && position < currentPosition;
                    final source = entry.index < sequence.length
                        ? sequence[entry.index]
                        : null;
                    final times = repeats[source] ?? 1;

                    return Opacity(
                      key: source == null
                          ? ValueKey(entry.index)
                          : ObjectKey(source),
                      opacity: alreadyPlayed ? .5 : 1.0,
                      child: SongListTile(
                        song: entry.song,
                        color: isCurrent
                            ? context.colorScheme.primaryContainer
                            : Colors.transparent,
                        onTap: (_) async {
                          await ref
                              .read(playbackControllerProvider.notifier)
                              .playQueueItem(entry.index);
                        },
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Repeat',
                              onPressed: source == null
                                  ? null
                                  : () async {
                                      final chosen = await showDialog<int>(
                                        context: context,
                                        builder: (context) =>
                                            _RepeatDialog(times: times),
                                      );
                                      if (chosen == null) return;
                                      ref
                                          .read(queueRepeatsProvider.notifier)
                                          .setTimes(source, chosen);
                                    },
                              icon: times > 1
                                  ? Text(
                                      '\u00d7$times',
                                      style: context.textTheme.titleMedium
                                          ?.copyWith(
                                        color: context.colorScheme.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    )
                                  : const Icon(
                                      FluentIcons.arrow_repeat_all_24_regular,
                                    ),
                            ),
                            IconButton(
                              tooltip: 'Remove from queue',
                              onPressed: () async {
                                await ref
                                    .read(playbackControllerProvider.notifier)
                                    .removeFromQueue(entry.index);
                              },
                              icon: const Icon(
                                FluentIcons.dismiss_circle_24_filled,
                              ),
                            ),
                            ReorderableDragStartListener(
                              index: position,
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
                );
              },
              error: (error, stackTrace) {
                return AsyncErrorView(
                  error: error,
                  stackTrace: stackTrace,
                );
              },
              loading: () {
                return const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2.0,
                    strokeCap: StrokeCap.round,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks how many times in total a queue item should play.
class _RepeatDialog extends HookWidget {
  const _RepeatDialog({required this.times});

  final int times;

  @override
  Widget build(BuildContext context) {
    final chosen = useState(times < 2 ? 2 : times);

    return AlertDialog(
      title: const Text('Repeat'),
      content: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: 'Fewer',
            onPressed: chosen.value > 2 ? () => chosen.value-- : null,
            icon: const Icon(FluentIcons.subtract_24_regular),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              '${chosen.value} times',
              style: context.textTheme.titleLarge,
            ),
          ),
          IconButton(
            tooltip: 'More',
            onPressed: chosen.value < 99 ? () => chosen.value++ : null,
            icon: const Icon(FluentIcons.add_24_regular),
          ),
        ],
      ),
      actions: [
        if (times > 1)
          TextButton(
            onPressed: () => Navigator.of(context).pop(1),
            child: const Text("Don't repeat"),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(chosen.value),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
