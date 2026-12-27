part of 'providers.dart';

/// When playback will stop by itself.
class SleepSetting {
  const SleepSetting.after(DateTime this.endsAt);
  const SleepSetting.endOfSong() : endsAt = null;

  /// Null to stop when the current song ends.
  final DateTime? endsAt;
}

/// The sleep timer, or null when it is off.
final sleepTimerProvider =
    NotifierProvider<SleepTimer, SleepSetting?>(SleepTimer.new);

class SleepTimer extends Notifier<SleepSetting?> {
  Timer? _timer;
  StreamSubscription<PositionDiscontinuity>? _songEnd;

  @override
  SleepSetting? build() {
    ref.onDispose(_cancel);
    return null;
  }

  void after(Duration duration) {
    _cancel();
    state = SleepSetting.after(DateTime.now().add(duration));
    _timer = Timer(duration, () async {
      off();
      await ref.read(audioPlayerProvider).pause();
    });
  }

  void atEndOfSong() {
    _cancel();
    state = const SleepSetting.endOfSong();
    final player = ref.read(audioPlayerProvider);
    // Reported when a song plays out, not when the user skips.
    _songEnd = player.positionDiscontinuityStream.listen((change) async {
      if (change.reason != PositionDiscontinuityReason.autoAdvance) return;
      off();
      await player.pause();
      await player.seek(Duration.zero);
    });
    // The last song of the queue ends without advancing, and stops by itself.
  }

  void off() {
    _cancel();
    state = null;
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
    _songEnd?.cancel();
    _songEnd = null;
  }
}
