import 'package:just_audio/just_audio.dart';

/// The default shuffle order, except that items added with "Play Next" follow
/// the current item instead of landing at a random place.
class QueueShuffleOrder extends DefaultShuffleOrder {
  QueueShuffleOrder({super.random});

  int? _after;

  /// Makes the next [insert] follow the item at playlist index [index]. The
  /// inserted items must go after it in the playlist.
  void insertNextAfter(int index) => _after = index;

  @override
  void insert(int index, int count) {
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
