import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tunes/pages/scan_filters.dart';

void main() {
  for (final keyboard in [0.0, 320.0]) {
    testWidgets('the filter sheet shows all of itself, keyboard $keyboard',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 890);
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => const ScanFilters().showFilterView(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final enable = tester.getRect(find.byType(Switch).last);
      expect(enable.bottom, lessThanOrEqualTo(890 - keyboard));
      expect(tester.widget<Switch>(find.byType(Switch).last).value, isTrue);
      expect(find.byTooltip('Choose a folder'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
