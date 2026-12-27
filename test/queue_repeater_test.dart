import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:tunes/utils/queue_repeater.dart';

void main() {
  final a = Object();
  final b = Object();

  QueueRepeater<Object> onA() =>
      QueueRepeater<Object>()..moveTo(a, LoopMode.all);

  test('three plays: two restarts, then the loop mode is given back', () {
    final repeater = onA();
    expect(repeater.set(a, 3, LoopMode.all), LoopMode.one);
    expect(repeater.restarted(LoopMode.one), isNull);
    expect(repeater.left[a], 2);
    expect(repeater.restarted(LoopMode.one), LoopMode.all);
    expect(repeater.left, isEmpty);
  });

  test('a later item starts repeating when the player reaches it', () {
    final repeater = onA();
    expect(repeater.set(b, 2, LoopMode.off), isNull);
    expect(repeater.moveTo(b, LoopMode.off), LoopMode.one);
  });

  test('leaving or skipping an item ends its repeats', () {
    final left = onA()..set(a, 5, LoopMode.off);
    expect(left.moveTo(b, LoopMode.one), LoopMode.off);
    expect(left.left, isEmpty);

    final skipped = onA()..set(a, 5, LoopMode.off);
    expect(skipped.cancelCurrent(LoopMode.one), LoopMode.off);
    expect(skipped.left, isEmpty);
  });

  test('a loop mode chosen during a repeat is kept', () {
    final repeater = onA()..set(a, 5, LoopMode.off);
    repeater.loopModeChanged(LoopMode.one);
    expect(repeater.left[a], 5);

    repeater.loopModeChanged(LoopMode.all);
    expect(repeater.left, isEmpty);
    expect(repeater.userLoopMode, isNull);
  });
}
