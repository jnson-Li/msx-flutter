import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_activation_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_simple_bind_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_activation_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_show_cards_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_main_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_result_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_simple_bind_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

class _ResultFlowFakeXCardRepository extends MSXXCardRepository {
  _ResultFlowFakeXCardRepository()
      : super(
          getHandler: ({required path, queryParameters}) async => null,
          postHandler: ({required path, data}) async => null,
        );

  List<Map<String, dynamic>> currentCards = <Map<String, dynamic>>[];
  String b2cStatus = 'reviewing';
  int fetchCardListCount = 0;

  @override
  Future<dynamic> getCardListV2(Map<String, dynamic> data) async {
    fetchCardListCount++;
    return <String, dynamic>{
      'list': List<dynamic>.from(currentCards),
    };
  }

  @override
  Future<dynamic> getCardType(Map<String, dynamic> data) async {
    return <String, dynamic>{
      'card_base_info': <dynamic>[],
      'card_ext_info': <dynamic>[],
    };
  }

  @override
  Future<dynamic> xcardCardV2B2cAuth(Map<String, dynamic> data) async {
    return <String, dynamic>{
      'status': b2cStatus,
      'needAuth': false,
      'reason': '',
    };
  }

  @override
  Future<dynamic> queryCardV2BindStatus({
    required String cardNo,
    dynamic id,
  }) async {
    return <String, dynamic>{'statusInformation': 1, 'email': null};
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

Widget _buildHostApp(Widget home, {Locale locale = const Locale('zh', 'CN')}) {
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
    Get.reset();
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  group('MSXXCardOpenCardResultPage 审核结果页与 5 秒轮询测试', () {
    testWidgets('审核中状态每 5 秒轮询 b2c-auth-status 并在切换为 approved 后自动停止轮询',
        (tester) async {
      int pollCount = 0;
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/b2c-auth-status') {
            pollCount++;
            if (pollCount < 3) {
              return {'status': 'reviewing', 'needAuth': false, 'reason': ''};
            }
            return {'status': 'approved', 'needAuth': false, 'reason': ''};
          }
          return null;
        },
      );

      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardResultPage(
            initialCardNumber: '8172121225629191',
            initialStatus: 'reviewing',
            repository: repo,
          ),
        ),
      );
      await tester.pump();

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.centerTitle, isTrue);
      expect(find.byKey(const Key('xcard_result_nav_title')), findsOneWidget);
      expect(find.text('开卡申请'), findsOneWidget);
      expect(find.text('审核中'), findsOneWidget);
      expect(
        find.byKey(const Key('xcard_result_status_svg_reviewing')),
        findsOneWidget,
      );
      expect(pollCount, 1);

      await tester.pump(const Duration(seconds: 5));
      expect(pollCount, 2);
      expect(find.text('审核中'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      expect(pollCount, 3);
      expect(find.text('开卡申请'), findsOneWidget);
      expect(find.text('审核通过'), findsOneWidget);
      expect(
        find.byKey(const Key('xcard_result_status_svg_approved')),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 10));
      expect(pollCount, 3);
    });

    testWidgets('审核未通过状态渲染 error.svg 图标、驳回原因并支持点击重新提交', (tester) async {
      String? resubmittedCard;
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/b2c-auth-status') {
            return {
              'status': 'rejected',
              'needAuth': false,
              'reason': '证件照片模糊，请重新拍摄上传',
            };
          }
          return null;
        },
      );

      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardResultPage(
            initialCardNumber: '8172121225629191',
            initialStatus: 'rejected',
            repository: repo,
            onResubmit: (cardNo) => resubmittedCard = cardNo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('开卡申请'), findsOneWidget);
      expect(find.text('审核未通过'), findsOneWidget);
      expect(
        find.byKey(const Key('xcard_result_status_svg_rejected')),
        findsOneWidget,
      );
      expect(find.text('失败原因：证件照片模糊，请重新拍摄上传'), findsOneWidget);

      await tester.tap(find.byKey(const Key('xcard_result_resubmit_btn')));
      await tester.pump();

      expect(resubmittedCard, '8172121225629191');
    });

    testWidgets('审核通过页面顶部居中展示多语言 page_title 标题', (tester) async {
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          return {'status': 'passed', 'needAuth': false, 'reason': ''};
        },
      );

      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardResultPage(
            initialCardNumber: '8172121225629191',
            initialStatus: 'approved',
            repository: repo,
          ),
          locale: const Locale('en', 'US'),
        ),
      );
      await tester.pumpAndSettle();

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.centerTitle, isTrue);
      expect(find.text('Card Application'), findsOneWidget);
      expect(find.text('Approved'), findsOneWidget);
    });

    testWidgets(
        '审核通过后点击「绑定银行卡」会一并弹出中间绑卡路由直达保活 XCard 首页，并刷新展示已绑定卡片',
        (tester) async {
      final repo = _ResultFlowFakeXCardRepository();
      Get.put(
        MSXXCardActivationController(
          repository: repo,
          authInfoFetcher: () async => null,
        ),
      );
      final xCardCtrl = Get.put(
        MSXXcardController(
          repository: repo,
          isLoggedIn: () => true,
        ),
      );

      final router = GoRouter(
        initialLocation: '/',
        routes: <RouteBase>[
          GoRoute(
            path: '/',
            builder: (context, state) => MSXXcardMainPage(
              showBackIcon: false,
              controller: xCardCtrl,
            ),
          ),
          GoRoute(
            path: '/xcard/bind-card',
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('bind_card_intermediate')),
            ),
          ),
          GoRoute(
            path: '/xcard/simple-bind',
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('simple_bind_intermediate')),
            ),
          ),
          GoRoute(
            path: '/xcard/open-card/result',
            builder: (context, state) => MSXXCardOpenCardResultPage(
              initialCardNumber: '8172121225629191',
              initialStatus: 'reviewing',
              repository: repo,
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 初始无卡：保活 XCard 首页渲染未绑卡引导页（MSXXCardActivationWidget）
      expect(find.byType(MSXXCardActivationWidget), findsOneWidget);
      expect(find.byKey(const Key('xcard_bind_bottom_btn')), findsOneWidget);

      // 模拟完整绑卡与开卡路由栈：/ -> /xcard/bind-card -> /xcard/simple-bind -> /xcard/open-card/result
      router.push('/xcard/bind-card');
      await tester.pumpAndSettle();
      router.push('/xcard/simple-bind');
      await tester.pumpAndSettle();
      router.push('/xcard/open-card/result');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('审核中'), findsOneWidget);

      // 后端审核变为 passed 且卡列表已生成该卡
      repo.b2cStatus = 'passed';
      repo.currentCards = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 99,
          'card_no': '817212 **** 9191',
          'cardNumber': '8172121225629191',
          'status': 'normal',
          'amount': '100',
          'level': 'level_silver',
        },
      ];

      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.text('审核通过'), findsOneWidget);
      expect(find.text('绑定银行卡'), findsOneWidget);

      // 点击「绑定银行卡」返回
      await tester.tap(find.byKey(const Key('xcard_result_back_home_btn')));
      await tester.pumpAndSettle();

      // 断言：1) 未停留在中间绑卡页；2) 保活 XCard 首页已刷新并展示已绑定卡片，不再展示绑卡页
      expect(find.text('simple_bind_intermediate'), findsNothing);
      expect(find.text('bind_card_intermediate'), findsNothing);
      expect(find.byType(MSXXCardActivationWidget), findsNothing);
      expect(find.byType(MSXXCardShowCardsWidget), findsOneWidget);
      expect(xCardCtrl.cardList.length, 1);
      expect(xCardCtrl.activeCardIndex.value, 0);
      expect(find.textContaining('9191'), findsOneWidget);
    });

    testWidgets(
        'MSXSimpleBindCardPage 绑卡成功点击「查看卡片」同样清空中间路由并重置选中第 1 张新卡',
        (tester) async {
      final repo = _ResultFlowFakeXCardRepository()
        ..b2cStatus = 'passed'
        ..currentCards = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'card_no': '493724 **** 0001',
            'status': 'normal',
            'amount': '10',
            'level': 'level_silver',
          },
          <String, dynamic>{
            'id': 2,
            'card_no': '493724 **** 0002',
            'status': 'normal',
            'amount': '20',
            'level': 'level_gold',
          },
        ];
      final xCardCtrl = Get.put(
        MSXXcardController(
          repository: repo,
          isLoggedIn: () => true,
        ),
      );

      final router = GoRouter(
        initialLocation: '/',
        routes: <RouteBase>[
          GoRoute(
            path: '/',
            builder: (context, state) => MSXXcardMainPage(
              showBackIcon: false,
              controller: xCardCtrl,
            ),
          ),
          GoRoute(
            path: '/xcard/bind-card',
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('bind_card_intermediate')),
            ),
          ),
          GoRoute(
            path: '/xcard/simple-bind',
            builder: (context, state) => const MSXSimpleBindCardPage(),
          ),
        ],
      );

      await tester.pumpWidget(
        MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 先切到第 2 张旧卡（index = 1）
      xCardCtrl.setActiveCardIndex(1);
      await tester.pumpAndSettle();
      expect(xCardCtrl.activeCardIndex.value, 1);

      // 从首页「绑卡」进入 /xcard/bind-card -> /xcard/simple-bind 并完成绑卡
      router.push('/xcard/bind-card');
      await tester.pumpAndSettle();
      router.push('/xcard/simple-bind');
      await tester.pumpAndSettle();

      final simpleCtrl = Get.find<MSXXcardSimpleBindController>();
      repo.currentCards = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 3,
          'card_no': '817212 **** 3333',
          'status': 'normal',
          'amount': '0',
          'level': 'level_silver',
        },
        ...repo.currentCards,
      ];
      simpleCtrl.viewState.value = 'success';
      await tester.pumpAndSettle();

      // 点击底部「查看卡片」按钮
      await tester.tap(
        find.text(
          Lt.of(tester.element(find.byType(MSXSimpleBindCardPage)))
              .xcard_simple_bind_view_card,
        ),
      );
      await tester.pumpAndSettle();

      // 断言直接回到首页、卡列表刷新为 3 张且自动切回第 1 张新卡（index = 0）
      expect(find.text('bind_card_intermediate'), findsNothing);
      expect(xCardCtrl.cardList.length, 3);
      expect(xCardCtrl.activeCardIndex.value, 0);
      expect(find.textContaining('3333'), findsOneWidget);
    });
  });
}
