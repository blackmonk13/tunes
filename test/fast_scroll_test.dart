import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tunes/components/fast_scroll.dart';

Widget list(int count) => MaterialApp(
      home: Scaffold(
        body: FastScroll(
          itemCount: count,
          labelBuilder: (index) => Text('at $index'),
          builder: (controller) => ListView.builder(
            controller: controller,
            itemCount: count,
            itemExtent: 50,
            itemBuilder: (context, index) => Text('row $index'),
          ),
        ),
      ),
    );

void main() {
  test('names are filed under their first letter', () {
    expect(sectionLetter('abba'), 'A');
    expect(sectionLetter('  Émile'), 'E');
    expect(sectionLetter('99 Luftballons'), '#');
    expect(sectionLetter(''), '#');
  });

  testWidgets('dragging the handle to the end reaches the last item',
      (tester) async {
    await tester.pumpWidget(list(500));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(FastScroll.handleKey)),
    );
    await gesture.moveBy(const Offset(0, 40));
    await gesture.moveBy(const Offset(0, 2000));
    await tester.pump();

    expect(find.text('at 499'), findsOneWidget);
    expect(find.text('row 499'), findsOneWidget);

    await gesture.up();
    await tester.pump();
    expect(find.textContaining('at '), findsNothing);
  });

  testWidgets('a short list has no handle', (tester) async {
    await tester.pumpWidget(list(10));
    await tester.pumpAndSettle();

    expect(find.byKey(FastScroll.handleKey), findsNothing);
  });
}
