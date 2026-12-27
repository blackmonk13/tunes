import 'package:just_audio/just_audio.dart';

/// Keeps count of the queue items set to play a number of times.
///
/// An item with plays left is held with [LoopMode.one]. Each method that can
/// change that returns the loop mode the player should switch to, or null to
/// leave it as it is. Items are told apart by identity, so the same song queued
/// twice has its own count in each place.
class QueueRepeater<T extends Object> {
  final _left = Map<T, int>.identity();
  T? _current;

  /// The user's own loop mode, while it is replaced to repeat an item.
  LoopMode? get userLoopMode => _userMode;
  LoopMode? _userMode;

  /// The plays left of each item that repeats, counting the one in progress.
  Map<T, int> get left => Map<T, int>.identity()..addAll(_left);

  /// Plays [item] [times] times in total. Below 2 it no longer repeats.
  LoopMode? set(T item, int times, LoopMode mode) {
    if (times < 2) {
      _left.remove(item);
    } else {
      _left[item] = times;
    }
    return _apply(mode);
  }

  /// The player is now on [item]. Leaving an item ends its repeats.
  LoopMode? moveTo(T? item, LoopMode mode) {
    if (identical(item, _current)) return null;
    if (_current != null) _left.remove(_current);
    _current = item;
    return _apply(mode);
  }

  /// The current item played to its end and started again.
  LoopMode? restarted(LoopMode mode) {
    final item = _current;
    final left = _left[item];
    if (item == null || left == null) return null;
    return set(item, left - 1, mode);
  }

  /// Ends the repeats of the current item, as when the user skips it.
  LoopMode? cancelCurrent(LoopMode mode) {
    _left.remove(_current);
    return _apply(mode);
  }

  /// The player reports [mode]. A choice made by the user during a repeat ends
  /// the repeat and is kept.
  void loopModeChanged(LoopMode mode) {
    if (_userMode == null || mode == LoopMode.one) return;
    _left.remove(_current);
    _userMode = null;
  }

  LoopMode? _apply(LoopMode mode) {
    if (_left.containsKey(_current)) {
      if (_userMode != null) return null;
      _userMode = mode;
      return LoopMode.one;
    }
    final restore = _userMode;
    _userMode = null;
    return restore;
  }
}
