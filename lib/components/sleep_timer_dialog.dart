import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tunes/providers/providers.dart';

/// Chooses when playback should stop by itself.
class SleepTimerDialog extends ConsumerWidget {
  const SleepTimerDialog({super.key});

  static const _minutes = [15, 30, 45, 60];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setting = ref.watch(sleepTimerProvider);
    final timer = ref.read(sleepTimerProvider.notifier);
    final endsAt = setting?.endsAt;

    Widget option(String label, VoidCallback choose) {
      return SimpleDialogOption(
        onPressed: () {
          choose();
          Navigator.of(context).pop();
        },
        child: Text(label),
      );
    }

    return SimpleDialog(
      title: const Text('Sleep timer'),
      children: [
        if (setting != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Text(
              endsAt == null
                  ? 'Stops when this song ends'
                  : 'Stops at '
                      '${TimeOfDay.fromDateTime(endsAt).format(context)}',
            ),
          ),
        for (final minutes in _minutes)
          option(
            '$minutes minutes',
            () => timer.after(Duration(minutes: minutes)),
          ),
        option('End of this song', timer.atEndOfSong),
        if (setting != null) option('Turn off', timer.off),
      ],
    );
  }
}
