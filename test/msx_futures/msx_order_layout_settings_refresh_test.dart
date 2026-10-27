import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_order_layout_preference.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_order_layout.dart';

// 在测试子类中观察监听生命周期，避免从外部访问 ChangeNotifier 的受保护成员。
class TestOrderLayoutPreference extends MSXFuturesOrderLayoutPreference {
  TestOrderLayoutPreference({required super.read, required super.write});

  bool get hasSubscribers => hasListeners;
}

Widget tradeLayout(String market, MSXFuturesOrderLayoutPreference preference) {
  return MSXFuturesOrderLayout(
    key: ValueKey(market),
    preference: preference,
    formBuilder: (width, layout) => SizedBox(
      key: ValueKey('$market-form'),
      width: width,
      height: 40,
      child: Text('form-${layout.value}'),
    ),
    bookBuilder: (width, layout) => SizedBox(
      key: ValueKey('$market-book'),
      width: width,
      height: 40,
      child: Text('book-${layout.value}'),
    ),
  );
}

void expectFormOnLeft(WidgetTester tester, String market, bool isLeft) {
  final form = tester.getRect(find.byKey(ValueKey('$market-form')));
  final book = tester.getRect(find.byKey(ValueKey('$market-book')));
  expect(form.left < book.left, isLeft);
  expect(form.width / book.width, closeTo(35 / 22, 0.001));
  expect(isLeft ? book.left - form.right : form.left - book.right,
      closeTo(16, 0.001));
}

void main() {
  testWidgets('普通/RWA 保活页双向同步下单布局，无需返回回调或行情刷新', (tester) async {
    int? saved = 0;
    final preference = TestOrderLayoutPreference(
      read: () => saved,
      write: (value) => saved = value,
    );
    Widget host(int index) => MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: IndexedStack(
              index: index,
              children: [
                tradeLayout('ordinary', preference),
                tradeLayout('rwa', preference),
              ],
            ),
          ),
        );

    // 使用真实下单区域保活两个 Tab；设置保存期间既不重新创建页面，也不模拟路由事件。
    await tester.pumpWidget(host(0));
    final ordinary = tester.element(find.byKey(const ValueKey('ordinary')));
    expectFormOnLeft(tester, 'ordinary', true);
    preference.save(1);
    await tester.pump();
    expect(saved, 1);
    expectFormOnLeft(tester, 'ordinary', false);
    expect(find.text('form-1', skipOffstage: false), findsNWidgets(2));
    await tester.pumpWidget(host(1));
    expectFormOnLeft(tester, 'rwa', false);

    // 从 RWA 反向修改，隐藏的普通合约页也更新；再次显示时保留原页面实例。
    preference.save(0);
    await tester.pump();
    expect(saved, 0);
    expectFormOnLeft(tester, 'rwa', true);
    expect(find.text('form-0', skipOffstage: false), findsNWidgets(2));
    await tester.pumpWidget(host(0));
    expect(
        tester.element(find.byKey(const ValueKey('ordinary'))), same(ordinary));
    expectFormOnLeft(tester, 'ordinary', true);
    await tester.pumpWidget(const SizedBox());
    expect(preference.hasSubscribers, isFalse);
    preference.save(1);
    await tester.pump();
    expect(tester.takeException(), isNull);
    preference.dispose();
  });

  // 启动时缺少/损坏的缓存回退到左侧；已有左右配置均按物理位置恢复。
  for (final saved in <int?>[null, -1, 0, 1, 9]) {
    testWidgets('下单布局恢复缓存 $saved', (tester) async {
      final preference = MSXFuturesOrderLayoutPreference(
        read: () => saved,
        write: (_) {},
      );
      await tester.pumpWidget(MaterialApp(
        home: tradeLayout('ordinary', preference),
      ));
      expectFormOnLeft(tester, 'ordinary', saved != 1);
      await tester.pumpWidget(const SizedBox());
      preference.dispose();
    });
  }

  test('保存后的配置能被重新创建的偏好恢复', () {
    int? saved;
    final preference = MSXFuturesOrderLayoutPreference(
      read: () => saved,
      write: (value) => saved = value,
    );
    preference.save(1);
    preference.dispose();
    final reopened = MSXFuturesOrderLayoutPreference(
      read: () => saved,
      write: (value) => saved = value,
    );
    expect(reopened.value, 1);
    reopened.dispose();
  });
}
