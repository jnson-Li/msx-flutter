import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_add_recommend_dialog.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  /// 以中文环境渲染指定页面，统一设置屏幕尺寸并在用例结束后恢复
  Future<void> pumpPage(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(780, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: home,
      ),
    );
    await tester.pump();
  }

  group('MSXAddRecommendCodeDialog 返佣说明文案', () {
    testWidgets('第一条文案按接口返回的现货、合约返佣基数拼接展示', (tester) async {
      await pumpPage(
        tester,
        const Scaffold(
          body: MSXAddRecommendCodeDialog(
            currentSliderValue: 0.6,
            spotCommissionRate: 0.3,
            futureCommissionRate: 0.45,
          ),
        ),
      );

      expect(find.text('手续费返佣基数 (现货30%，合约45%)'), findsOneWidget);
      expect(find.text('实际返佣=返佣基数*返佣比例'), findsOneWidget);
      expect(find.text('· '), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('返佣基数不再写死，随接口数值变化且不受 double 精度影响', (tester) async {
      await pumpPage(
        tester,
        const Scaffold(
          body: MSXAddRecommendCodeDialog(
            currentSliderValue: 0.6,
            spotCommissionRate: 0.58,
            futureCommissionRate: 0.2309,
          ),
        ),
      );

      expect(find.text('手续费返佣基数 (现货58%，合约23.09%)'), findsOneWidget);
      expect(find.textContaining('现货30%'), findsNothing);
    });

    testWidgets('接口未返回返佣基数时对应数值显示 --', (tester) async {
      await pumpPage(
        tester,
        const Scaffold(
          body: MSXAddRecommendCodeDialog(
            currentSliderValue: 0.6,
            futureCommissionRate: 0.45,
          ),
        ),
      );

      expect(find.text('手续费返佣基数 (现货--，合约45%)'), findsOneWidget);
    });

    testWidgets('说明文案占满剩余宽度且不限制行数，超长时可换行', (tester) async {
      await pumpPage(
        tester,
        const Scaffold(
          body: MSXAddRecommendCodeDialog(
            currentSliderValue: 0.6,
            spotCommissionRate: 0.3,
            futureCommissionRate: 0.45,
          ),
        ),
      );

      for (final text in ['手续费返佣基数 (现货30%，合约45%)', '实际返佣=返佣基数*返佣比例']) {
        final tip = find.text(text);
        final widget = tester.widget<Text>(tip);
        // 不限制行数且允许软换行，超长时折行而不是截断
        expect(widget.maxLines, isNull);
        expect(widget.softWrap, isNot(false));
        expect(widget.overflow, isNull);
        // 文案位于 Expanded 内，宽度受父级约束，换行后与首行文字左对齐
        expect(find.ancestor(of: tip, matching: find.byType(Expanded)),
            findsWidgets);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('showAddDialog 将 profileInfo 中的返佣基数传入弹窗', (tester) async {
      final profileInfo = MSXProfileInfo.fromJson({
        'spotCommissionRate': 0.3,
        'futureCommissionRate': 0.45,
      });
      await pumpPage(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showAddDialog(context, 0.6, profileInfo: profileInfo),
              child: const Text('open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('手续费返佣基数 (现货30%，合约45%)'), findsOneWidget);
    });
  });

  group('MSXProfileInfo 返佣基数字段解析', () {
    test('解析 spotCommissionRate 和 futureCommissionRate，整数下发时转为 double', () {
      final info = MSXProfileInfo.fromJson({
        'spotCommissionRate': 0.3,
        'futureCommissionRate': 1,
      });

      expect(info.spotCommissionRate, 0.3);
      expect(info.futureCommissionRate, 1.0);
      expect(info.toJson()['spotCommissionRate'], 0.3);
      expect(info.toJson()['futureCommissionRate'], 1.0);
    });

    test('接口未返回返佣基数字段时为 null', () {
      final info = MSXProfileInfo.fromJson({});

      expect(info.spotCommissionRate, isNull);
      expect(info.futureCommissionRate, isNull);
    });
  });
}
