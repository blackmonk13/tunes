part of 'providers.dart';

/// The plays left of the queue items set to repeat.
final queueRepeatsProvider =
    NotifierProvider<QueueRepeats, Map<IndexedAudioSource, int>>(
  QueueRepeats.new,
);

class QueueRepeats extends Notifier<Map<IndexedAudioSource, int>> {
  final _repeater = QueueRepeater<IndexedAudioSource>();
  late AudioPlayer _player;
  bool _editing = false;

  @override
  Map<IndexedAudioSource, int> build() {
    _player = ref.watch(audioPlayerProvider);

    final subscriptions = [
      _player.currentIndexStream.listen((_) => _moved()),
      _player.sequenceStream.listen((_) => _moved()),
      _player.loopModeStream.listen((mode) {
        _repeater.loopModeChanged(mode);
        _publish();
      }),
      // A song that starts over by itself is reported as advancing to itself.
      _player.positionDiscontinuityStream.listen((change) {
        if (change.reason != PositionDiscontinuityReason.autoAdvance) return;
        if (change.previousEvent.currentIndex != change.event.currentIndex) {
          return;
        }
        _switchTo(_repeater.restarted(_player.loopMode));
      }),
    ];
    ref.onDispose(() {
      for (final subscription in subscriptions) {
        subscription.cancel();
      }
    });

    return _repeater.left;
  }

  /// The loop mode the user chose, which a repeat may be replacing for now.
  LoopMode get userLoopMode => _repeater.userLoopMode ?? _player.loopMode;

  /// Plays [source] [times] times in total before the queue moves on.
  void setTimes(IndexedAudioSource source, int times) {
    _moved();
    _switchTo(_repeater.set(source, times, _player.loopMode));
  }

  /// Ends the current repeat. Call before skipping, as the player would
  /// otherwise start the same song again.
  Future<void> cancelCurrent() async {
    final mode = _repeater.cancelCurrent(_player.loopMode);
    _publish();
    if (mode != null) await _player.setLoopMode(mode);
  }

  /// Runs [edit], which moves or removes queue items. The player reports the
  /// new queue before the new place of the current song, which would look like
  /// a skip and end its repeats.
  Future<void> duringQueueEdit(Future<void> Function() edit) async {
    final current = _currentSource();
    _editing = true;
    try {
      await edit();
      if (current != null && _player.sequence.contains(current)) {
        await _player.currentIndexStream
            .firstWhere((_) => identical(_currentSource(), current))
            .timeout(const Duration(seconds: 2));
      }
    } on TimeoutException {
      // The player went to another song after all.
    } finally {
      _editing = false;
      _moved();
    }
  }

  IndexedAudioSource? _currentSource() {
    final sequence = _player.sequence;
    final index = _player.currentIndex;
    return index == null || index >= sequence.length ? null : sequence[index];
  }

  void _moved() {
    if (_editing) return;
    _switchTo(_repeater.moveTo(_currentSource(), _player.loopMode));
  }

  void _switchTo(LoopMode? mode) {
    _publish();
    if (mode != null) unawaited(_player.setLoopMode(mode));
  }

  void _publish() {
    final left = _repeater.left;
    // Called while building too, when there is no state to compare with yet.
    if (stateOrNull != null && !mapEquals(stateOrNull, left)) state = left;
  }
}
