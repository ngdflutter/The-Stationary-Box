import 'package:active_ecommerce_flutter/ui_elements/expandable_html.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(String html) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: SizedBox(width: 340, child: ExpandableHtml(html: html)),
        ),
      ),
    );

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('short text: shown in full, no Show more / Show less',
      (tester) async {
    await tester.pumpWidget(_host('<p>Liner Colour Pen</p>'));
    await _settle(tester);
    expect(find.text('Liner Colour Pen'), findsOneWidget);
    expect(find.text('Show more'), findsNothing);
    expect(find.text('Show less'), findsNothing);
  });

  testWidgets('long text: Show more expands, Show less collapses',
      (tester) async {
    final long = List.generate(
            30, (i) => '<p>Line $i of a long product description.</p>')
        .join();
    await tester.pumpWidget(_host(long));
    await _settle(tester);

    final box = find.byType(ExpandableHtml);
    final collapsedHeight = tester.getSize(box).height;
    expect(find.text('Show more'), findsOneWidget);
    expect(find.text('Show less'), findsNothing);

    await tester.tap(find.text('Show more'));
    await _settle(tester);
    expect(find.text('Show less'), findsOneWidget);
    expect(tester.getSize(box).height, greaterThan(collapsedHeight + 100));

    await tester.ensureVisible(find.text('Show less'));
    await tester.pump();
    await tester.tap(find.text('Show less'));
    await _settle(tester);
    expect(find.text('Show more'), findsOneWidget);
    expect(tester.getSize(box).height, closeTo(collapsedHeight, 1));
  });

  testWidgets('empty description shows a placeholder, no toggle',
      (tester) async {
    await tester.pumpWidget(_host('<p>&nbsp;</p>'));
    await _settle(tester);
    expect(find.text('No description available.'), findsOneWidget);
    expect(find.text('Show more'), findsNothing);
  });
}
