import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/material.dart';

/// What can be done with the selected songs, in place of the list's header.
class SelectionBar extends StatelessWidget {
  const SelectionBar({
    super.key,
    required this.count,
    required this.onClose,
    required this.onPlayNext,
    required this.onQueue,
    required this.onAddToPlaylist,
  });

  final int count;
  final VoidCallback onClose;
  final VoidCallback onPlayNext;
  final VoidCallback onQueue;
  final VoidCallback onAddToPlaylist;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Row(
        children: [
          IconButton(
            tooltip: 'Clear selection',
            icon: const Icon(FluentIcons.dismiss_24_regular),
            onPressed: onClose,
          ),
          Expanded(child: Text('$count selected')),
          IconButton(
            tooltip: 'Play next',
            icon: const Icon(FluentIcons.arrow_next_24_regular),
            onPressed: onPlayNext,
          ),
          IconButton(
            tooltip: 'Queue',
            icon: const Icon(FluentIcons.reading_list_add_24_regular),
            onPressed: onQueue,
          ),
          IconButton(
            tooltip: 'Add to playlist',
            icon: const Icon(FluentIcons.receipt_add_24_regular),
            onPressed: onAddToPlaylist,
          ),
        ],
      ),
    );
  }
}
