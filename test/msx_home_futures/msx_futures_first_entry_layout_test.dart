import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_controller.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_home_futures/msx_futures_trade_announcements.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_order_layout.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_form_stack.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_popular_activity_widget.dart';
import 'package:msx/msx_widgets/msx_trade_fee_deduction.dart';

import '../msx_fee_deduction/msx_fee_deduction_controller_test.dart'
    show FakeFeeSource;
import '../msx_fee_deduction/msx_fee_deduction_model_test.dart'
    show feeOverviewJson;

void main() {
  setUp(() async => Lokalise.initMock());

  test('首进公告快照不受迟到响应影响，下次进入可采用最新未读公告', () async {
    final response = Completer<List<MSXNotificationPopularActivityModel>>();
    final dismissed = <String?>{};
    var requests = 0;
    final announcements = MSXFuturesTradeAnnouncements(
      scope: () => 'qa|cn|account',
      load: () {
        requests++;
        return response.future;
      },
      unread: (items) =>
          items.where((item) => !dismissed.contains(item.id)).toList(),
    );

    final prefetch = announcements.prefetch();
    final firstEntry = announcements.snapshot();
    expect(announcements.prefetch(), same(prefetch));
    expect(firstEntry, isEmpty);
    final notice = MSXNotificationPopularActivityModel(title: '公告')..id = '1';
    response.complete([notice]);
    await prefetch;

    expect(requests, 1);
    expect(firstEntry, isEmpty);
    expect(announcements.snapshot(), [notice]);
    dismissed.add('1');
    expect(announcements.snapshot(), isEmpty);
  });

  test('切换上下文后旧公告请求不能覆盖当前缓存或清除当前在途标记', () async {
    var scope = 'first';
    final responses = List.generate(
      3,
      (_) => Completer<List<MSXNotificationPopularActivityModel>>(),
    );
    var requests = 0;
    final announcements = MSXFuturesTradeAnnouncements(
      scope: () => scope,
      load: () => responses[requests++].future,
      unread: (items) => items,
    );
    final oldRequest = announcements.prefetch();
    scope = 'second';
    final otherRequest = announcements.prefetch();
    scope = 'first';
    final currentRequest = announcements.prefetch();
    responses[0].complete([
      MSXNotificationPopularActivityModel(title: '过期'),
    ]);
    responses[1].complete([]);
    await Future.wait([oldRequest, otherRequest]);
    expect(announcements.snapshot(), isEmpty);
    expect(announcements.prefetch(), same(currentRequest));
    final fresh = MSXNotificationPopularActivityModel(title: '最新');
    responses[2].complete([fresh]);
    await currentRequest;
    expect(announcements.snapshot(), [fresh]);
  });

  for (final result in ['enabled', 'disabled', 'failed', 'wide-enabled']) {
    testWidgets('首次概览 $result 时正式表单只布局一次，盘口同帧等高', (tester) async {
      final wide = result == 'wide-enabled';
      final enabled = result == 'enabled' || wide;
      if (wide) {
        await tester.binding.setSurfaceSize(const Size(1000, 700));
        addTearDown(() => tester.binding.setSurfaceSize(null));
      }
      const formKey = ValueKey('form');
      const bookKey = ValueKey('book');
      const placeholderKey = ValueKey('placeholder');
      const footerKey = ValueKey('footer');
      final reply = Completer<MSXFeeDeductionOverview>();
      final source = FakeFeeSource()..read = (_) => reply.future;
      final controller = MSXFeeDeductionController(
        source: source,
        accountIdentity: () => 'account',
      );
      final preference = ValueNotifier<int?>(0);
      addTearDown(controller.dispose);
      addTearDown(preference.dispose);

      final pending = controller.load(
        const MSXFeeDeductionTarget(
          productLine: 'CRYPTO_FUTURES',
          symbolId: '640',
          symbol: 'sol_usdt',
          scope: 'uType',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const Text('交易对'),
                  MSXFuturesOrderLayout(
                    preference: preference,
                    chartBuilder: (_) => const SizedBox.shrink(),
                    formBuilder: (_, __) => MSXFuturesOrderFormGate(
                      controller: controller,
                      placeholder: const SizedBox(
                        key: placeholderKey,
                        height: 210,
                      ),
                      child: Column(
                        key: formKey,
                        children: [
                          const SizedBox(height: 100),
                          MSXTradeFeeDeduction(controller: controller),
                          const SizedBox(key: footerKey, height: 100),
                        ],
                      ),
                    ),
                    bookBuilder: (_, __) => const SizedBox(key: bookKey),
                  ),
                  const Text('持仓'),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      final header = tester.getTopLeft(find.text('交易对'));
      expect(find.byKey(formKey), findsNothing);
      expect(find.text('持仓'), findsOneWidget);
      expect(tester.getSize(find.byKey(bookKey)).height, 210);
      if (result == 'failed') {
        reply.completeError(TimeoutException('overview'));
      } else {
        reply.complete(
          MSXFeeDeductionOverview.fromJson({
            ...feeOverviewJson(productLine: 'CRYPTO_FUTURES'),
            'lineEnabled': enabled,
          }),
        );
      }
      await pending;
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byKey(placeholderKey), findsNothing);
      expect(
        find.byType(CupertinoSwitch),
        enabled ? findsOneWidget : findsNothing,
      );
      final form = tester.getRect(find.byKey(formKey));
      final book = tester.getRect(find.byKey(bookKey));
      expect(form.height, enabled ? 236 : 200);
      expect(book.top, form.top);
      expect(book.bottom, form.bottom);
      if (wide) expect(book.right + 16, form.left);
      expect(tester.getTopLeft(find.text('交易对')), header);
      final footer = tester.getTopLeft(find.byKey(footerKey));
      final positionTabs = tester.getTopLeft(find.text('持仓'));
      await tester.pump();
      expect(tester.getTopLeft(find.byKey(footerKey)), footer);
      expect(tester.getTopLeft(find.text('持仓')), positionTabs);
      expect(tester.getRect(find.byKey(bookKey)), book);
    });
  }
}
