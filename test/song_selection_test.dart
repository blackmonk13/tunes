import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tunes/utils/media_query.dart';
import 'package:tunes/views/songs_list_view.dart';

Song song(int id) => Song(
      title: 'Song $id',
      filePath: '/music/$id.mp3',
      lastModified: 0,
      duration: 1000,
      size: 1000,
    )..id = id;

class _TwoSongs extends SongsQuery {
  @override
  Future<List<Song>> build({
    int? limit,
    int? offset,
    SongQueryType queryType = SongQueryType.all,
    String? query,
    String? searchQuery,
    List<int> indices = const [],
  }) async =>
      [song(1), song(2)];
}

/// A tile holds a tap back for a moment, in case a second one follows.
Future<void> settleTap(WidgetTester tester) async {
  await tester.pump(kDoubleTapTimeout);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a long press starts selecting, and taps add to it',
      (tester) async {
    final played = <int>[];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songsCountProvider().overrideWith((ref) async => 2),
          songsQueryProvider(limit: SongsListView.pageSize, offset: 0)
              .overrideWith(_TwoSongs.new),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SongsListView(onTap: (song) => played.add(song.id)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Song 1'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);

    await tester.tap(find.text('Song 2'));
    await settleTap(tester);
    expect(find.text('2 selected'), findsOneWidget);
    expect(played, isEmpty);

    await tester.tap(find.byTooltip('Clear selection'));
    await tester.pumpAndSettle();
    expect(find.textContaining('selected'), findsNothing);

    await tester.tap(find.text('Song 2'));
    await settleTap(tester);
    expect(played, [2]);
  });
}
