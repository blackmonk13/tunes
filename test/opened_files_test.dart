import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tunes/components/opened_files.dart';
import 'package:tunes/utils/external_songs.dart';
import 'package:tunes/utils/opened_file.dart';

void main() {
  testWidgets('a waiting file is handed over once, at start and on resume',
      (tester) async {
    Map<String, Object?>? waiting = {
      'uri': 'content://files/1',
      'name': 'first.mp3',
      'size': 10,
      'path': null,
    };
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(openedFilesChannel, (call) async {
      final file = waiting;
      waiting = null;
      return file;
    });
    final opened = <String>[];

    await tester.pumpWidget(
      OpenedFiles(
        onOpened: (file) async => opened.add(file.uri),
        child: const SizedBox(),
      ),
    );
    await tester.pump();
    expect(opened, ['content://files/1']);

    void resume() {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    }

    resume();
    await tester.pump();
    expect(opened, hasLength(1));

    waiting = {'uri': 'content://files/2'};
    resume();
    await tester.pump();
    expect(opened, ['content://files/1', 'content://files/2']);
  });

  test('a file outside the library keeps one negative id', () {
    final first = externalSong('content://a', name: 'A song.flac');
    final second = externalSong('content://b', name: 'Another.mp3');

    expect(first.title, 'A song');
    expect(isExternal(first), isTrue);
    expect(second.id, isNot(first.id));
    expect(externalSong('content://a').id, first.id);
  });
}
