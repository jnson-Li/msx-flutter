import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_email_suggestions.dart';

void main() {
  test('contains all expected email domains in order', () {
    expect(MSXEmailSuggestions.domains, [
      'gmail.com',
      'hotmail.com',
      'yahoo.com',
      '163.com',
      'qq.com',
      'outlook.com',
      'icloud.com',
    ]);
  });

  testWidgets('scrolls both ways without selecting and selects last email',
      (tester) async {
    String? selected;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: MSXEmailSuggestions(
            email: 'person@old.com',
            textStyle: const TextStyle(fontSize: 14),
            onSelected: (value) => selected = value,
          ),
        ),
      ),
    ));
    final list = find.byType(ListView);
    final scrollable =
        find.descendant(of: list, matching: find.byType(Scrollable));
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.maxScrollExtent, greaterThan(0));
    await tester.drag(list, const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
    expect(selected, isNull);
    await tester.drag(list, const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(position.pixels, 0);
    // 滚动到底部并选择最后一项 icloud.com
    await tester.drag(list, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('person@icloud.com'));
    expect(selected, 'person@icloud.com');
    expect(tester.takeException(), isNull);
  });
}
