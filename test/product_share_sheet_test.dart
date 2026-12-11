import 'package:active_ecommerce_flutter/ui_elements/product_share_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const link = 'https://thestationerybox.com/product/lovely-colours-highlighter';
  String? clipboard;
  final shared = <String>[];

  setUp(() {
    clipboard = null;
    shared.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
  });

  Future<void> open(WidgetTester tester,
      {String name = 'Lovely Colours Highlighter (Pack Of 6)',
      String shareLink = link}) async {
    tester.view.physicalSize = const Size(640, 1400); // 320dp: narrow phone
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => ProductShareSheet.show(context,
                  name: name,
                  price: '₹180.00',
                  link: shareLink,
                  onShare: (text) async => shared.add(text)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('Copy puts the real link on the clipboard', (tester) async {
    await open(tester);
    expect(find.text('Share this product'), findsOneWidget);
    expect(find.text('₹180.00'), findsOneWidget);

    await tester.tap(find.text('Copy'));
    await tester.pump();
    expect(clipboard, link);
    expect(find.text('Copied'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
  });

  testWidgets('closing right after Copy does not crash', (tester) async {
    await open(tester);
    await tester.tap(find.text('Copy'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
    expect(find.text('Share this product'), findsNothing);
  });

  testWidgets('Share sends the product name and link', (tester) async {
    await open(tester);
    await tester.tap(find.text('Share via apps'));
    await tester.pumpAndSettle();
    expect(shared, ['Lovely Colours Highlighter (Pack Of 6)\n$link']);
  });

  testWidgets('no link: message shown and Share disabled', (tester) async {
    await open(tester, shareLink: '');
    expect(find.text('This product has no share link yet.'), findsOneWidget);
    expect(find.text('Copy'), findsNothing);
    await tester.tap(find.text('Share via apps'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(shared, isEmpty);
  });

  testWidgets('very long name fits on a narrow phone', (tester) async {
    await open(tester, name: 'Super ' * 40);
    expect(tester.takeException(), isNull);
  });
}
