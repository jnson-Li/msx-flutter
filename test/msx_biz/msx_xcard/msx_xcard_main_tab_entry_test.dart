import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_personal_center_header_cards.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_activation_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_auth_transactions_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_transaction_records_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_activation_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_show_cards_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_main_page.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 隔离网络的 XCard 仓储测试桩：默认拦截全部未显式重写的 GET/POST 请求，记录卡列表、卡种与状态轮询请求次数并支持异步竞态模拟
class TabEntryTestXCardRepository extends MSXXCardRepository {
  TabEntryTestXCardRepository({
    MSXXCardGetHandler? getHandler,
    MSXXCardPostHandler? postHandler,
  }) : super(
          getHandler:
              getHandler ?? ({required path, queryParameters}) async => null,
          postHandler: postHandler ?? ({required path, data}) async => null,
        );

  Future<dynamic> Function(Map<String, dynamic> data)? onGetCardListV2;
  int cardListFetchCount = 0;
  int cardTypeFetchCount = 0;
  int b2cAuthFetchCount = 0;
  int bindStatusFetchCount = 0;

  @override
  Future<dynamic> getCardListV2(Map<String, dynamic> data) async {
    cardListFetchCount++;
    if (onGetCardListV2 != null) {
      return onGetCardListV2!(data);
    }
    return <String, dynamic>{'list': <dynamic>[]};
  }

  @override
  Future<dynamic> xcardCardV2B2cAuth(Map<String, dynamic> data) async {
    b2cAuthFetchCount++;
    return const <String, dynamic>{};
  }

  @override
  Future<dynamic> queryCardV2BindStatus({
    required String cardNo,
    dynamic id,
  }) async {
    bindStatusFetchCount++;
    return const <String, dynamic>{};
  }

  @override
  Future<dynamic> getCardType(Map<String, dynamic> data) async {
    cardTypeFetchCount++;
    return <String, dynamic>{
      'card_base_info': <dynamic>[],
      'card_ext_info': <dynamic>[],
    };
  }

  @override
  Future<dynamic> xcardCardAuthTransaction(Map<String, dynamic> data) async {
    return <String, dynamic>{'list': <dynamic>[], 'count': 0};
  }

  @override
  Future<dynamic> cardOperationTransaction(Map<String, dynamic> data) async {
    return <String, dynamic>{'list': <dynamic>[], 'count': 0};
  }

  @override
  Future<dynamic> getCardCashback(Map<String, dynamic> data) async {
    return <String, dynamic>{'list': <dynamic>[], 'count': 0};
  }
}

/// 构建带主题与多语言代理的测试宿主组件
Widget _buildThemedApp(
  Widget home, {
  Locale locale = const Locale('zh', 'CN'),
}) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: home,
    ),
  );
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    Get.testMode = true;
    Get.reset();
  });

  tearDown(() {
    Get.reset();
  });

  group('个人中心顶部快捷卡片 - 移除 XCard 入口回归测试', () {
    testWidgets('仅并列展示福利中心与邀请好友，不再渲染 XCard 入口（中英文）', (tester) async {
      var rewardsTapCount = 0;
      var inviteTapCount = 0;

      await tester.pumpWidget(
        _buildThemedApp(
          Scaffold(
            body: MSXPersonalCenterHeaderCards(
              onTapRewardsHub: () => rewardsTapCount++,
              onTapInvitation: () => inviteTapCount++,
            ),
          ),
          locale: const Locale('zh', 'CN'),
        ),
      );
      await tester.pumpAndSettle();

      // 中文环境下仅展示“福利中心”与“邀请好友”，不含 XCard 文案或 SVG 卡片入口
      expect(find.text('福利中心'), findsOneWidget);
      expect(find.text('邀请好友'), findsOneWidget);
      expect(find.text('XCard'), findsNothing);
      expect(find.byType(SvgPicture), findsNothing);

      await tester.tap(find.text('福利中心'));
      await tester.pump();
      expect(rewardsTapCount, 1);

      await tester.tap(find.text('邀请好友'));
      await tester.pump();
      expect(inviteTapCount, 1);

      // 英文环境下同样不包含 XCard 入口
      await tester.pumpWidget(
        _buildThemedApp(
          Scaffold(
            body: MSXPersonalCenterHeaderCards(
              onTapRewardsHub: () => rewardsTapCount++,
              onTapInvitation: () => inviteTapCount++,
            ),
          ),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('XCard'), findsNothing);
      expect(find.byType(InkWell), findsNWidgets(2));
    });
  });

  group('MSXXcardController - 登录态边界、退出清理与并发防旧覆盖测试', () {
    test('未登录状态下初始化与主动拉取均不调用私有卡列表接口', () async {
      final repo = TabEntryTestXCardRepository();
      final controller = Get.put(
        MSXXcardController(
          repository: repo,
          isLoggedIn: () => false,
        ),
      );

      await controller.fetchCardList();

      expect(repo.cardListFetchCount, 0);
      expect(controller.cardList, isEmpty);
      expect(controller.isCardListLoading.value, isFalse);
      expect(controller.cardPrivacyInfo.value, isNull);
    });

    test('登录后正常加载、退出登录立即清空卡片与隐私数据并丢弃在途旧响应、重新登录后刷新', () async {
      var loggedIn = true;
      final inFlightBeforeLogout = Completer<Map<String, dynamic>>();
      var useDelayedResponse = false;

      final repo = TabEntryTestXCardRepository()
        ..onGetCardListV2 = (_) async {
          if (useDelayedResponse) {
            return inFlightBeforeLogout.future;
          }
          return <String, dynamic>{
            'list': <dynamic>[
              <String, dynamic>{
                'id': 1,
                'card_no': 'CARD_USER_A',
                'cardNumber': '409636******1111',
                'status': 'normal',
              },
            ],
          };
        };

      final controller = Get.put(
        MSXXcardController(
          repository: repo,
          isLoggedIn: () => loggedIn,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(repo.cardListFetchCount, 1);
      expect(controller.cardList, hasLength(1));
      controller.cardPrivacyInfo.value = <String, dynamic>{
        'cvv': '999',
        'expireDate': '12/30',
      };

      // 模拟登出前发起一笔慢请求，随后用户退出登录
      useDelayedResponse = true;
      final staleFuture = controller.fetchCardList(showLoading: false);

      loggedIn = false;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await Future<void>.delayed(Duration.zero);

      expect(controller.cardList, isEmpty);
      expect(controller.cardPrivacyInfo.value, isNull);
      expect(controller.activeCardIndex.value, 0);
      expect(controller.isCardListLoading.value, isFalse);

      // 登出前的旧请求迟到返回，不得回写已退出账号的卡片数据
      inFlightBeforeLogout.complete(<String, dynamic>{
        'list': <dynamic>[
          <String, dynamic>{
            'id': 99,
            'card_no': 'STALE_CARD_USER_A',
            'status': 'normal',
          },
        ],
      });
      await staleFuture;
      expect(controller.cardList, isEmpty);

      // 切换新账号重新登录：触发新请求并加载新账号卡列表
      useDelayedResponse = false;
      repo.onGetCardListV2 = (_) async => <String, dynamic>{
            'list': <dynamic>[
              <String, dynamic>{
                'id': 2,
                'card_no': 'CARD_USER_B',
                'cardNumber': '409636******2222',
                'status': 'normal',
              },
            ],
          };
      loggedIn = true;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await Future<void>.delayed(Duration.zero);

      expect(controller.cardList, hasLength(1));
      expect(controller.cardList.first['card_no'], 'CARD_USER_B');
    });
  });

  group('MSXXcardMainPage - 底部 Tab 嵌入模式与切换刷新组件测试', () {
    testWidgets('showBackIcon=false 时隐藏顶栏返回按钮并在切回钱包 Tab 时刷新卡列表',
        (tester) async {
      final repo = TabEntryTestXCardRepository();
      Get.put(
        MSXXCardActivationController(
          repository: repo,
          authInfoFetcher: () async => null,
        ),
      );
      final controller = MSXXcardController(
        repository: repo,
        isLoggedIn: () => true,
      );

      await tester.pumpWidget(
        _buildThemedApp(
          MSXXcardMainPage(
            showBackIcon: false,
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 顶栏标题为 XCard，且不渲染顶栏返回按钮（MSXJCAppBar 内无返回 InkWell）
      final appBarFinder = find.byType(MSXJCAppBar);
      expect(appBarFinder, findsOneWidget);
      expect(
        find.descendant(of: appBarFinder, matching: find.byType(InkWell)),
        findsNothing,
      );
      expect(repo.cardListFetchCount, 1);

      // 模拟主页底部切回钱包（XCard）Tab（index = 3），触发卡列表刷新
      eventBus.fire(MSXAppTabSelectEvent(type: 'wallet', index: 3));
      await tester.pumpAndSettle();
      expect(repo.cardListFetchCount, 2);

      // 切换到其他 Tab（如行情 index = 1）时不重复触发 XCard 刷新
      eventBus.fire(MSXAppTabSelectEvent(type: 'market', index: 1));
      await tester.pumpAndSettle();
      expect(repo.cardListFetchCount, 2);
    });

    testWidgets('默认独立路由模式（showBackIcon=true）保留顶栏返回按钮', (tester) async {
      final repo = TabEntryTestXCardRepository();
      Get.put(
        MSXXCardActivationController(
          repository: repo,
          authInfoFetcher: () async => null,
        ),
      );
      final controller = MSXXcardController(
        repository: repo,
        isLoggedIn: () => true,
      );

      await tester.pumpWidget(
        _buildThemedApp(
          MSXXcardMainPage(
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final appBarFinder = find.byType(MSXJCAppBar);
      expect(
        find.descendant(of: appBarFinder, matching: find.byType(InkWell)),
        findsOneWidget,
      );
    });

    testWidgets(
        'PageView 底部 Tab 模式（有卡用户）：首次进入展示骨架屏，切离再切回保活不闪骨架屏，静默更新数据并在切离时隐藏隐私明文',
        (tester) async {
      final firstLoadCompleter = Completer<Map<String, dynamic>>();
      final silentRefreshCompleter = Completer<Map<String, dynamic>>();
      var callIndex = 0;

      final repo = TabEntryTestXCardRepository()
        ..onGetCardListV2 = (_) {
          callIndex++;
          if (callIndex == 1) {
            return firstLoadCompleter.future;
          }
          if (callIndex == 2) {
            return silentRefreshCompleter.future;
          }
          throw Exception('network jitter on silent refresh');
        };

      final pageController = PageController(initialPage: 0);
      addTearDown(pageController.dispose);

      // 模拟 MSXMainPage 的 PageView 底部导航结构（index 0 = 首页，index 3 = XCard）
      await tester.pumpWidget(
        _buildThemedApp(
          PageView(
            controller: pageController,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              const SizedBox(key: Key('mock_home_tab')),
              const SizedBox(key: Key('mock_market_tab')),
              const SizedBox(key: Key('mock_trade_tab')),
              MSXXcardMainPage(
                showBackIcon: false,
                controller: MSXXcardController(
                  repository: repo,
                  isLoggedIn: () => true,
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pump();

      // 1. 首次切入 XCard Tab（index = 3）：在途请求期间展示骨架屏
      pageController.jumpToPage(3);
      eventBus.fire(MSXAppTabSelectEvent(type: 'wallet', index: 3));
      await tester.pump();

      expect(find.byKey(MSXXcardMainPage.skeletonKey), findsOneWidget);
      expect(repo.cardListFetchCount, 1);

      // 首屏请求返回 1 张卡，骨架屏消失并渲染卡片视图
      firstLoadCompleter.complete(<String, dynamic>{
        'list': <dynamic>[
          <String, dynamic>{
            'id': 1,
            'card_no': 'CARD_KEEP_ALIVE_1',
            'cardNumber': '409636******8463',
            'balance': '100.00',
            'currency': 'USD',
            'status': 'normal',
            'isValidActivation': 1,
          },
        ],
      });
      await tester.pumpAndSettle();

      expect(find.byKey(MSXXcardMainPage.skeletonKey), findsNothing);
      expect(find.byType(MSXXCardShowCardsWidget), findsOneWidget);
      final xcardController = Get.find<MSXXcardController>();
      expect(xcardController.hasLoadedCardList.value, isTrue);

      // 模拟用户已通过 2FA 查看了卡片 CVV 明文与交易记录持卡人明文
      xcardController.cardPrivacyInfo.value = <String, dynamic>{
        'cvv': '888',
        'expireDate': '08/29',
      };
      final txCtrl = Get.put(
        MSXXCardTransactionRecordsController(repository: repo),
        tag: 'CARD_KEEP_ALIVE_1',
      )..holderVisible.value = true;

      // 2. 切离 XCard Tab 到首页（index = 0）：控制器与页面保活不被销毁，同时自动收起 CVV 与持卡人隐私明文
      pageController.jumpToPage(0);
      eventBus.fire(MSXAppTabSelectEvent(type: 'home', index: 0));
      await tester.pumpAndSettle();

      expect(Get.isRegistered<MSXXcardController>(), isTrue);
      expect(identical(Get.find<MSXXcardController>(), xcardController), isTrue);
      expect(xcardController.cardPrivacyInfo.value, isNull);
      expect(txCtrl.holderVisible.value, isFalse);

      // 3. 再次切回 XCard Tab（index = 3）：请求仍在途中时直接秒开现有卡片内容，绝不触发骨架屏
      pageController.jumpToPage(3);
      eventBus.fire(MSXAppTabSelectEvent(type: 'wallet', index: 3));
      await tester.pump();

      expect(repo.cardListFetchCount, 2);
      expect(xcardController.isCardListLoading.value, isFalse);
      expect(find.byKey(MSXXcardMainPage.skeletonKey), findsNothing);
      expect(find.byType(MSXXCardShowCardsWidget), findsOneWidget);

      // 后台静默刷新返回新余额，无感更新卡片数据
      silentRefreshCompleter.complete(<String, dynamic>{
        'list': <dynamic>[
          <String, dynamic>{
            'id': 1,
            'card_no': 'CARD_KEEP_ALIVE_1',
            'cardNumber': '409636******8463',
            'balance': '268.50',
            'currency': 'USD',
            'status': 'normal',
            'isValidActivation': 1,
          },
        ],
      });
      await tester.pumpAndSettle();

      expect(xcardController.cardList.first['balance'], '268.50');
      expect(find.byKey(MSXXcardMainPage.skeletonKey), findsNothing);

      // 4. 第三次切回时即使后台静默刷新发生网络抖动，也保留已有卡片页面，不闪回错误页
      pageController.jumpToPage(0);
      eventBus.fire(MSXAppTabSelectEvent(type: 'home', index: 0));
      await tester.pump();
      pageController.jumpToPage(3);
      eventBus.fire(MSXAppTabSelectEvent(type: 'wallet', index: 3));
      await tester.pumpAndSettle();

      expect(repo.cardListFetchCount, 3);
      expect(xcardController.cardListErrorStatus.value, isNull);
      expect(find.byType(MSXXCardShowCardsWidget), findsOneWidget);
    });

    testWidgets(
        'PageView 底部 Tab 模式（无卡用户）与退出登录边界：无卡切回不闪骨架屏，登出清理缓存且不未登录挂载申卡组件',
        (tester) async {
      var loggedIn = true;
      final silentRefreshCompleter = Completer<Map<String, dynamic>>();
      var callIndex = 0;

      final repo = TabEntryTestXCardRepository()
        ..onGetCardListV2 = (_) async {
          callIndex++;
          if (callIndex == 1) {
            return <String, dynamic>{'list': <dynamic>[]};
          }
          if (callIndex == 2) {
            return silentRefreshCompleter.future;
          }
          return <String, dynamic>{
            'list': <dynamic>[
              <String, dynamic>{
                'id': 2,
                'card_no': 'CARD_NEW_USER',
                'cardNumber': '409636******9999',
                'balance': '50.00',
                'currency': 'USD',
                'status': 'normal',
                'isValidActivation': 1,
              },
            ],
          };
        };

      Get.put(
        MSXXCardActivationController(
          repository: repo,
          authInfoFetcher: () async => null,
        ),
      );

      final pageController = PageController(initialPage: 3);
      addTearDown(pageController.dispose);

      await tester.pumpWidget(
        _buildThemedApp(
          PageView(
            controller: pageController,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              const SizedBox(key: Key('mock_home_tab')),
              const SizedBox(key: Key('mock_market_tab')),
              const SizedBox(key: Key('mock_trade_tab')),
              MSXXcardMainPage(
                showBackIcon: false,
                controller: MSXXcardController(
                  repository: repo,
                  isLoggedIn: () => loggedIn,
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 首轮加载完成返回空列表，展示申卡/绑卡组件
      expect(find.byType(MSXXCardActivationWidget), findsOneWidget);
      expect(find.byKey(MSXXcardMainPage.skeletonKey), findsNothing);
      final initialCardTypeCount = repo.cardTypeFetchCount;

      // 切离到首页再切回 XCard：即使 cardList 为空，因 hasLoadedCardList=true 也走静默刷新，不闪骨架屏
      pageController.jumpToPage(0);
      eventBus.fire(MSXAppTabSelectEvent(type: 'home', index: 0));
      await tester.pump();

      pageController.jumpToPage(3);
      eventBus.fire(MSXAppTabSelectEvent(type: 'wallet', index: 3));
      await tester.pump();

      expect(repo.cardListFetchCount, 2);
      expect(find.byKey(MSXXcardMainPage.skeletonKey), findsNothing);
      expect(find.byType(MSXXCardActivationWidget), findsOneWidget);

      silentRefreshCompleter.complete(<String, dynamic>{'list': <dynamic>[]});
      await tester.pumpAndSettle();

      // 模拟用户在后台退出登录：切回首页并触发登出事件，不得在未登录状态下重新挂载申卡组件请求卡种接口
      final xcardController = Get.find<MSXXcardController>();
      Get.put(
        MSXXCardAuthTransactionsController(repository: repo),
        tag: 'TEMP_OLD_CARD',
      );
      xcardController.cardList.assignAll(<dynamic>[
        <String, dynamic>{'card_no': 'TEMP_OLD_CARD'},
      ]);

      pageController.jumpToPage(0);
      loggedIn = false;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await tester.pumpAndSettle();

      expect(xcardController.hasLoadedCardList.value, isFalse);
      expect(xcardController.cardList, isEmpty);
      expect(
        Get.isRegistered<MSXXCardAuthTransactionsController>(
          tag: 'TEMP_OLD_CARD',
        ),
        isFalse,
      );
      expect(repo.cardTypeFetchCount, initialCardTypeCount);

      // 切换新账号重新登录后切入 XCard Tab，正常展示新账号卡片
      loggedIn = true;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await tester.pumpAndSettle();
      pageController.jumpToPage(3);
      await tester.pumpAndSettle();

      expect(xcardController.cardList, hasLength(1));
      expect(xcardController.cardList.first['card_no'], 'CARD_NEW_USER');
      expect(find.byType(MSXXCardShowCardsWidget), findsOneWidget);
      expect(repo.b2cAuthFetchCount, 1);
      expect(repo.bindStatusFetchCount, 1);
    });

    testWidgets('独立路由模式（showBackIcon=true）不开启 PageView 保活，卸载时正常释放自建控制器',
        (tester) async {
      final repo = TabEntryTestXCardRepository();
      Get.put(
        MSXXCardActivationController(
          repository: repo,
          authInfoFetcher: () async => null,
        ),
      );
      final pageController = PageController(initialPage: 1);
      addTearDown(pageController.dispose);

      await tester.pumpWidget(
        _buildThemedApp(
          PageView(
            controller: pageController,
            children: [
              const SizedBox(key: Key('other_page')),
              MSXXcardMainPage(
                showBackIcon: true,
                controller: MSXXcardController(
                  repository: repo,
                  isLoggedIn: () => true,
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(Get.isRegistered<MSXXcardController>(), isTrue);

      // showBackIcon=true 时 wantKeepAlive=false，滑出视口后正常触发 dispose 并删除控制器
      pageController.jumpToPage(0);
      await tester.pumpAndSettle();
      expect(Get.isRegistered<MSXXcardController>(), isFalse);
    });
  });
}
