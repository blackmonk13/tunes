import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tunes/utils/queue_shuffle_order.dart';

void main() {
  QueueShuffleOrder shuffled() => QueueShuffleOrder(random: Random(1))
    ..insert(0, 6)
    ..shuffle(initialIndex: 2);

  test('play next follows the current item when shuffled', () {
    final order = shuffled();
    final before = List.of(order.indices);

    order
      ..insertNextAfter(2)
      ..insert(3, 2);

    final shifted = [for (final i in before) i >= 3 ? i + 2 : i];
    expect(order.indices, [2, 3, 4, ...shifted.skip(1)]);
  });

  test('only the next insert follows the current item', () {
    final order = shuffled()
      ..insertNextAfter(2)
      ..insert(3, 1);
    final expected = QueueShuffleOrder(random: Random(7))
      ..indices.addAll(order.indices);

    order.insert(7, 1);

    expect(order.indices.toSet(), {...expected.indices, 7});
    expect(order.indices.length, 8);
  });
}
