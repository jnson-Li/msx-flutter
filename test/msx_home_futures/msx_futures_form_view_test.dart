import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_home_futures/msx_futures_page_list.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_form_view.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_unavailable_form.dart';
import 'package:msx/msx_widgets/msx_trade_fee_deduction.dart';

Widget host(Widget child) => MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      navigatorObservers: [LifecycleObserver()],
      home: Scaffold(body: SizedBox(width: 210, child: child)),
    );

void main() {
  setUp(() async => Lokalise.initMock());

  testWidgets('enabled form forwards margin, position and order interactions',
      (tester) async {
    var marginTaps = 0;
    var orderTaps = 0;
    final positions = <bool>[];
    var isOpen = true;
    await tester.pumpWidget(host(StatefulBuilder(builder: (context, setState) {
      return MSXFuturesFormView(
        settings: MSXFuturesFormSettings(children: [
          MSXFuturesSettingPill(text: '20X', onTap: () => marginTaps++),
        ]),
        positionSelector: MSXFuturesPositionSelector(
          isOpen: isOpen,
          onChanged: (value) {
            positions.add(value);
            setState(() => isOpen = value);
          },
        ),
        fields: const [SizedBox(height: 36)],
        footer: [
          MSXFuturesFormOrderButton(
            title: 'submit',
            color: Colors.red,
            onPressed: () => orderTaps++,
            subtitle: const Text('quantity'),
          ),
        ],
      );
    })));
    await tester.pumpAndSettle();
    final strings = Lt.of(tester.element(find.byType(MSXFuturesFormView)));
    await tester.tap(find.text('20X'));
    await tester.tap(find.text(strings.flutter_futures_close_position));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.flutter_futures_open_position));
    await tester.pumpAndSettle();
    await tester.tap(find.text('submit'));
    expect(marginTaps, 1);
    expect(positions, [false, true]);
    expect(orderTaps, 1);
    expect(find.text('quantity'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('买卖按钮连点期间只提交一次，前一笔结束后可以下新单',
      (tester) async {
    final controller = MSXSymbolChangeController();
    addTearDown(controller.dispose);
    final key = GlobalKey<_OrderPageState>();
    await tester.pumpWidget(ProviderScope(
      child: host(_OrderPage(key: key, controller: controller)),
    ));
    await tester.pumpAndSettle();
    final page = key.currentState!;
    await tester.tap(find.text('buy'));
    await tester.tap(find.text('buy'));
    await tester.tap(find.text('sell'));
    await tester.pump();
    expect(page.submitted, [true]);

    page.response.complete();
    await tester.pumpAndSettle();
    await tester.tap(find.text('sell'));
    await tester.pumpAndSettle();
    expect(page.submitted, [true, false]);
  });

  testWidgets('shared slider preserves the business reset key and callback',
      (tester) async {
    final key = GlobalKey<MSXJCDiamondNodeSlisderState>();
    final changes = <int>[];
    await tester.pumpWidget(host(MSXFuturesQuantitySlider(
      width: 196,
      sliderKey: key,
      onChanged: changes.add,
    )));
    await tester.pumpAndSettle();
    final originalState = key.currentState!;
    originalState.updateValue(0.5);
    await tester.pump();
    expect(key.currentState!.value, 0.5);
    await tester.drag(
        find.byType(MSXJCDiamondNodeSlisder), const Offset(50, 0));
    // 原合约滑杆在松手后延迟 250ms 隐藏气泡，推进时间以完成这一既有行为。
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(changes, isNotEmpty);
    originalState.updateValue(0);
    await tester.pump();
    expect(key.currentState, same(originalState));
    expect(key.currentState!.value, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RWA futures open and close selector matches contract colors',
      (tester) async {
    await tester
        .pumpWidget(host(const MSXFuturesPositionSelector(isOpen: true)));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(MSXFuturesPositionSelector));
    final colors = context.cvColors();
    final selector = tester.widget<CustomSlidingSegmentedControl<int>>(
        find.byType(CustomSlidingSegmentedControl<int>));
    expect((selector.decoration as BoxDecoration).color, colors.container);
    expect(
        (selector.thumbDecoration as BoxDecoration).color, colors.layerActive);
  });

  testWidgets('unavailable RWA form shares controls and disables every action',
      (tester) async {
    await tester.pumpWidget(
        host(const MSXFuturesUnavailableForm(height: 480, isRwa: true)));
    await tester.pumpAndSettle();
    expect(find.byType(MSXFuturesFormView), findsOneWidget);
    expect(find.byType(MSXFuturesSettingPill), findsNWidgets(2));
    final strings = Lt.of(tester.element(find.byType(MSXFuturesFormView)));
    expect(find.text(strings.full_warehouse), findsOneWidget);
    expect(find.text('1X'), findsOneWidget);
    // 无有效合约 ID 时不能展示账户偏好入口。
    expect(find.byType(MSXTradeFeeDeduction), findsNothing);
    expect(find.byType(MSXFuturesPositionSelector), findsOneWidget);
    expect(find.byType(MSXFuturesQuantitySlider), findsOneWidget);
    final slider = tester
        .widget<MSXJCDiamondNodeSlisder>(find.byType(MSXJCDiamondNodeSlisder));
    expect(slider.isEnabled, isFalse);
    for (final button in tester.widgetList<MSXFuturesFormOrderButton>(
        find.byType(MSXFuturesFormOrderButton))) {
      expect(button.onPressed, isNull);
    }
    final colors = tester.element(find.byType(MSXFuturesFormView)).cvColors();
    final orderButtons = tester.widgetList<MSXFuturesFormOrderButton>(
        find.byType(MSXFuturesFormOrderButton));
    expect(orderButtons.map((button) => button.color),
        [colors.positiveA40, colors.negativeA40]);
    await tester.tap(find.text('1X'));
    await tester.tap(find.text(strings.flutter_futures_close_position),
        warnIfMissed: false);
    // 禁用滑杆通过 IgnorePointer 拦截，因此此处预期不会命中滑杆。
    await tester.drag(
        find.byType(MSXFuturesQuantitySlider), const Offset(90, 0),
        warnIfMissed: false);
    await tester.tap(find.text(strings.futures_buy_open_long));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<MSXFuturesPositionSelector>(
                find.byType(MSXFuturesPositionSelector))
            .isOpen,
        isTrue);
    expect(find.text('BTC'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // 验证保存的普通合约右侧布局仍可用，同时物理位置不受 RTL 祖先影响。
  for (final alignLeft in [true, false]) {
    testWidgets('settings preserve physical alignment: left=$alignLeft',
        (tester) async {
      await tester.pumpWidget(host(Directionality(
        textDirection: TextDirection.rtl,
        child: MSXFuturesFormSettings(
          alignLeft: alignLeft,
          children: const [MSXFuturesSettingPill(text: '20X')],
        ),
      )));
      await tester.pumpAndSettle();
      final row = tester.getRect(find.byType(MSXFuturesFormSettings));
      final pill = tester.getRect(find.byType(MSXFuturesSettingPill));
      expect(alignLeft ? pill.left : pill.right,
          closeTo(alignLeft ? row.left : row.right, 0.01));
      expect(tester.takeException(), isNull);
    });
  }
}

class _OrderPage extends MSXJCHomeFuturesPageList {
  _OrderPage({super.key, required MSXSymbolChangeController controller})
      : super(
          coinType: MSXKlineMarketType.uType,
          openFuturesDrawer: (_) {},
          symbolChangeController: controller,
        );

  @override
  _OrderPageState createState() => _OrderPageState();
}

class _OrderPageState extends MSX_JCHomeFuturesPageListState {
  final response = Completer<void>();
  final submitted = <bool>[];

  @override
  void initializeTradingPage() {}

  @override
  void onLifecycleEvent(LifecycleEvent event) {}

  @override
  Future<bool> confirmAddOrder(bool isBuy, bool Function() isCurrent) async =>
      true;

  @override
  Future<bool> canSubmitAddOrder(bool Function() isCurrent) async => true;

  @override
  Future<void> submitAddOrder(bool isBuy, bool Function() isCurrent) {
    submitted.add(isBuy);
    return response.future;
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        MSXFuturesFormOrderButton(
          title: 'buy',
          color: Colors.green,
          onPressed: () => unawaited(submitOrderFromForm(true)),
        ),
        MSXFuturesFormOrderButton(
          title: 'sell',
          color: Colors.red,
          onPressed: () => unawaited(submitOrderFromForm(false)),
        ),
      ]);
}
