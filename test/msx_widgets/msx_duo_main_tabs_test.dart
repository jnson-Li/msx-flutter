import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_show_cards_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_main_page.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_home_card_model.dart';
import 'package:msx/msx_home/msx_new/msx_widget/msx_home_container_list_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_tab_controller.dart';
import '../msx_biz/msx_xcard/msx_xcard_main_tab_entry_test.dart'
    show TabEntryTestXCardRepository;

Widget host(Widget child) => MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: child),
    ));

class _XCardTransactionsRepository extends TabEntryTestXCardRepository {
  int transactionRequests = 0;

  @override
  Future<dynamic> cardOperationTransaction(Map<String, dynamic> data) async {
    transactionRequests++;
    final card = data['card_no'];
    return {
      'list': [
        {
          'order_no': 'RECORD-$card',
          'amt': '42.25',
          'fee': '0.05',
          'received_amount': '42.20',
          'type': 7,
          'status': 'success',
          'card_holder_name': 'Fixture Private',
        },
      ],
      'count': 1,
    };
  }
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    Get.testMode = true;
    Get.reset();
  });
  tearDown(Get.reset);

  testWidgets('首页真实列表根据卡片类型跨列，窗口变化保留卡片 State', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(host(MSX_HomeListView(
      cards: [
        MSXHomeCardModel(id: 'balance', type: MSXHomeCardType.balance),
        MSXHomeCardModel(id: 'fear', type: MSXHomeCardType.fearGreedIndex),
        MSXHomeCardModel(id: 'community', type: MSXHomeCardType.community),
      ],
      cardBuilder: (card) => SizedBox(
          height: 80,
          child: TextField(decoration: InputDecoration(labelText: card.id))),
    )));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'kept');
    final state = tester.state(find.byType(TextField).at(1));
    tester.view.physicalSize = const Size(900, 1000);
    await tester.pump();
    expect(tester.getSize(find.byType(TextField).first).width, 900);
    expect(tester.getTopLeft(find.byType(TextField).at(1)).dy,
        tester.getTopLeft(find.byType(TextField).at(2)).dy);
    expect(
        identical(tester.state(find.byType(TextField).at(1)), state), isTrue);
    expect(find.text('kept'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('资产账户侧栏保留当前账户、正文状态及跳转型末项行为', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var external = 0;
    await tester.pumpWidget(host(MSXJCTabController(
      duoSidebar: true,
      marginTop: 0,
      titles: const ['Overview', 'FUND', 'IPO'],
      callback: (_) => external++,
      tabPages: const [Text('overview body'), TextField()],
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FUND'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'account filter');
    final state = tester.state(find.byType(TextField));
    tester.view.physicalSize = const Size(900, 1000);
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(3));
    expect(
        tester.widget<ListTile>(find.byType(ListTile).at(1)).selected, isTrue);
    expect(identical(tester.state(find.byType(TextField)), state), isTrue);
    await tester.tap(find.text('IPO'));
    await tester.pumpAndSettle();
    expect(external, greaterThan(0));
    expect(find.text('account filter'), findsOneWidget);
    tester.view.physicalSize = const Size(390, 1000);
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.text('account filter'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('XCard真实页面折叠保留卡片与记录Tab，隐藏隐私且不重复拉卡列表', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = TabEntryTestXCardRepository()
      ..onGetCardListV2 = (_) async => {
            'list': [
              {
                'id': 1,
                'card_no': 'TEST_CARD',
                'cardNumber': '****1234',
                'balance': '50.00',
                'currency': 'USD',
                'status': 'normal',
                'isValidActivation': 1
              }
            ],
          };
    final controller =
        MSXXcardController(repository: repo, isLoggedIn: () => true);
    await tester.pumpWidget(
        host(MSXXcardMainPage(controller: controller, showBackIcon: false)));
    await tester.pumpAndSettle();
    expect(find.byType(MSXXCardShowCardsWidget), findsOneWidget);
    final cardState = tester.state(find.byType(MSXXCardShowCardsWidget));
    final tabContext = tester.element(find.byType(TabBar));
    final tabs = DefaultTabController.of(tabContext);
    tabs.animateTo(1);
    await tester.pumpAndSettle();
    final requests = repo.cardListFetchCount;
    controller.cardPrivacyInfo.value = {'cvv': 'TEST_ONLY'};
    tester.view.physicalSize = const Size(900, 1000);
    await tester.pumpAndSettle();
    expect(controller.cardPrivacyInfo.value, isNull);
    expect(
        identical(
            tester.state(find.byType(MSXXCardShowCardsWidget)), cardState),
        isTrue);
    expect(
        DefaultTabController.of(tester.element(find.byType(TabBar))).index, 1);
    expect(repo.cardListFetchCount, requests);
    tester.view.physicalSize = const Size(390, 1000);
    await tester.pumpAndSettle();
    expect(
        DefaultTabController.of(tester.element(find.byType(TabBar))).index, 1);
    expect(repo.cardListFetchCount, requests);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('已绑卡 XCard 宽屏单列居中，折叠保留交易记录，切卡更新列表',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 1000);
    tester.view.padding = const FakeViewPadding(left: 60, right: 84);
    addTearDown(tester.view.reset);
    var loggedIn = true;
    final repo = _XCardTransactionsRepository()
      ..onGetCardListV2 = (_) async => {
            'list': [
              for (final card in ['A', 'B'])
                {
                  'id': card,
                  'card_no': card,
                  'cardNumber': '****1234',
                  'balance': '50.00',
                  'currency': 'USD',
                  'status': 'normal',
                  'isValidActivation': 1,
                },
            ],
          };
    final controller =
        MSXXcardController(repository: repo, isLoggedIn: () => loggedIn);
    await tester.pumpWidget(
        host(MSXXcardMainPage(controller: controller, showBackIcon: false)));
    await tester.pumpAndSettle();
    final preview = find.byKey(const Key('xcard_transaction_preview'));
    final carousel = find.byType(MSXXCardShowCardsWidget, skipOffstage: false);
    final carouselState = tester.state(carousel);
    final wallet = find.byType(NestedScrollView);
    final walletScroll = tester.state(wallet);
    expect(preview, findsNothing);
    final walletRect = tester.getRect(wallet);
    expect(walletRect.center.dx, closeTo((60 + 1100 - 84) / 2, .01));
    expect(tester.getSize(wallet).width, lessThanOrEqualTo(560));
    expect(tester.getRect(carousel).center.dx, closeTo(walletRect.center.dx, .01));

    final tabs = DefaultTabController.of(tester.element(find.byType(TabBar)));
    tabs.animateTo(1);
    await tester.pumpAndSettle();
    final record = find.text('RECORD-A');
    await tester.ensureVisible(record);
    final requests = repo.transactionRequests;
    await tester.tap(record);
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
    expect(record, findsOneWidget);
    expect(find.text('42.25 USD'), findsWidgets);
    expect(repo.transactionRequests, requests);

    tester.view.physicalSize = const Size(390, 1000);
    tester.view.padding = const FakeViewPadding();
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
    expect(tester.state(carousel), same(carouselState));
    expect(tester.state(find.byType(NestedScrollView)), same(walletScroll));
    expect(DefaultTabController.of(tester.element(find.byType(TabBar))),
        same(tabs));
    tester.view.physicalSize = const Size(1100, 1000);
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
    expect(record, findsOneWidget);
    expect(repo.transactionRequests, requests);

    controller.setActiveCardIndex(1);
    await tester.pumpAndSettle();
    expect(record, findsNothing);
    expect(find.text('RECORD-B'), findsOneWidget);
    controller.setActiveCardIndex(0);
    await tester.pumpAndSettle();
    expect(record, findsOneWidget);
    expect(preview, findsNothing);
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
    loggedIn = false;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
    expect(record, findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
