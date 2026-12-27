import 'package:flutter_test/flutter_test.dart';
import 'package:tunes/utils/playlist_order.dart';

void main() {
  int same(int id) => id;

  test('listed songs come first in their order, new ones after', () {
    expect(inOrder([1, 2, 3, 4], [3, 1], same), [3, 1, 2, 4]);
  });

  test('ids of songs no longer there are ignored', () {
    expect(inOrder([1, 2], [9, 2, 2], same), [2, 1]);
  });
}
