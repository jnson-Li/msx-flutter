import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_personal_center_header_cards.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_activation_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_main_page.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 隔离网络的 XCard 仓储测试桩：记录卡列表与卡种请求次数并支持异步竞态模拟
class TabEntryTestXCardRepository extends MSXXCardRepository {
  TabEntryTestXCardRepository({super.postHandler});

  Future<dynamic> Function(Map<String, dynamic> data)? onGetCardListV2;
  int cardListFetchCount = 0;

  @override
  Future<dynamic> getCardListV2(Map<String, dynamic> data) async {
    cardListFetchCount++;
    if (onGetCardListV2 != null) {
      return onGetCardListV2!(data);
    }
    return <String, dynamic>{'list': <dynamic>[]};
  }

  @override
  Future<dynamic> getCardType(Map<String, dynamic> data) async {
    return <String, dynamic>{'list': <dynamic>[]};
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
  });
}
