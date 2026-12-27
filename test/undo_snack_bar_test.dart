import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tunes/utils/extensions.dart';

void main() {
  Future<void> show(WidgetTester tester, VoidCallback onUndo) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  context.showUndoSnackBar(message: 'Removed', onUndo: onUndo),
              child: const Text('remove'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('remove'));
    await tester.pumpAndSettle();
  }

  testWidgets('Undo runs the callback', (tester) async {
    var undone = false;
    await show(tester, () => undone = true);

    await tester.tap(find.text('Undo'));
    expect(undone, isTrue);
  });

  testWidgets('the offer goes away by itself', (tester) async {
    await show(tester, () {});

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
  });
}
