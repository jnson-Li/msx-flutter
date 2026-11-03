import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_empty.dart';

void main() {
  testWidgets('空状态单按钮宽度随文案自适应并居中', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 390,
          child: MSXEmpty(
            type: MSXEmptyType.network,
            size: MSXEmptySize.small,
            title: 'title',
            description: 'desc',
            buttonLabel: 'Retry',
            onButtonTap: () {},
          ),
        ),
      ),
    ));
    await tester.pump();

    final rect = tester.getRect(find.byKey(MSXEmpty.buttonKey));
    // 设计稿按钮高 32、左右内边距 12，不应撑满 390 宽度。
    expect(rect.height, 32);
    expect(rect.width, lessThan(120));
    expect(rect.center.dx, closeTo(195, 0.5));
  });
}
