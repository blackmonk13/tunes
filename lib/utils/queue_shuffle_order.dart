import 'package:just_audio/just_audio.dart';

/// The default shuffle order, except that items added with "Play Next" follow
/// the current item instead of landing at a random place, and that it can be
/// restored or rearranged by hand.
class QueueShuffleOrder extends DefaultShuffleOrder {
  QueueShuffleOrder({super.random});

  int? _after;
  List<int>? _restored;
  ({int from, int to})? _move;

  /// Uses [order] when the same number of items is next set on the player.
  void restore(List<int> order) => _restored = List.of(order);

  /// Makes the next [shuffle] move one place in the order instead.
  void moveNext(int from, int to) => _move = (from: from, to: to);

  @override
  void shuffle({int? initialIndex}) {
    final move = _move;
    _move = null;
    if (move == null) {
      super.shuffle(initialIndex: initialIndex);
      return;
    }
    indices.insert(move.to, indices.removeAt(move.from));
  }

  /// Makes the next [insert] follow the item at playlist index [index]. The
  /// inserted items must go after it in the playlist.
  void insertNextAfter(int index) => _after = index;

  @override
  void insert(int index, int count) {
    final restored = _restored;
    if (restored != null &&
        indices.isEmpty &&
        index == 0 &&
        count == restored.length) {
      _restored = null;
      indices.addAll(restored);
      return;
    }

    final after = _after;
    _after = null;
    if (after == null) {
      super.insert(index, count);
      return;
    }

    for (var i = 0; i < indices.length; i++) {
      if (indices[i] >= index) indices[i] += count;
    }
    indices.insertAll(
      indices.indexOf(after) + 1,
      List.generate(count, (i) => index + i),
    );
  }
}
