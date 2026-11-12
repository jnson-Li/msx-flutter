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
  List<Map<String, dynamic>> b2cAuthPayloads = <Map<String, dynamic>>[];
  String b2cStatus = 'reviewing';
  String b2cReason = '';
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
  Future<dynamic> xcardCardV2CreatedCheck(Map<String, dynamic> data) async {
    return <String, dynamic>{'isInputEmail': false, 'reason': ''};
  }

  @override
  Future<dynamic> xcardCardV2B2cAuth(Map<String, dynamic> data) async {
    b2cAuthPayloads.add(Map<String, dynamic>.from(data));
    return <String, dynamic>{
      'status': b2cStatus,
      'needAuth': false,
      'reason': b2cReason,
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
      expect(find.text('返回'), findsOneWidget);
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
      expect(find.text('返回'), findsOneWidget);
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
      expect(find.text('Back'), findsOneWidget);
    });

    testWidgets(
        '审核通过后底部按钮文案为「返回」，点击会一并弹出中间绑卡路由直达保活 XCard 首页并刷新展示已绑定卡片',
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
      expect(find.text('返回'), findsOneWidget);
      expect(find.text('绑定银行卡'), findsNothing);

      // 点击「返回」回到 XCard 首页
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

    testWidgets(
        'MSXXCardOpenCardResultPage 入参对齐 Web authPayload：16 位纯数字传 cardNumber，脱敏掩码+id 仅传整数 id，仅脱敏掩码不发请求',
        (tester) async {
      final payloads = <Map<String, dynamic>?>[];
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/b2c-auth-status') {
            payloads.add(data);
            return {'status': 'passed', 'needAuth': false, 'reason': ''};
          }
          return null;
        },
      );

      // 1. 传入卡片 id + 脱敏掩码卡号 -> 仅发送 {'id': 9001}，绝不发送掩码 cardNumber
      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardResultPage(
            key: const ValueKey('result_by_id'),
            initialCardId: '9001',
            initialCardNumber: '409636******7549',
            initialStatus: 'approved',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(payloads.length, 1);
      expect(payloads[0], {'id': 9001});
      expect(payloads[0]!.containsKey('cardNumber'), isFalse);

      // 2. 传入 16 位明文纯数字卡号 -> 仅发送 {'cardNumber': '8172121225629191'}
      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardResultPage(
            key: const ValueKey('result_by_plain_card'),
            initialCardNumber: '8172121225629191',
            initialStatus: 'approved',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(payloads.length, 2);
      expect(payloads[1], {'cardNumber': '8172121225629191'});
      expect(payloads[1]!.containsKey('id'), isFalse);

      // 3. 仅传入含 * 的脱敏掩码卡号且无 id -> 跳过请求，避免触发后端 12215
      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardResultPage(
            key: const ValueKey('result_masked_only'),
            initialCardNumber: '409636******7549',
            initialStatus: 'approved',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(payloads.length, 2);
    });

    testWidgets(
        'XCard 首页 B2C 横幅与结果页对齐 Web 链路：rejected 横幅按 id 进入审核结果页，点击「重新上传材料」跳转 simple-bind，输入 16 位卡号后进入 open-card',
        (tester) async {
      final repo = _ResultFlowFakeXCardRepository()
        ..b2cStatus = 'rejected'
        ..b2cReason = '手持证件照不清晰'
        ..currentCards = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 9002,
            'card_no': '409636******7549',
            'cardNumber': '409636******7549',
            'status': 'normal',
            'amount': '0',
            'level': 'level_silver',
          },
        ];
      final xCardCtrl = Get.put(
        MSXXcardController(
          repository: repo,
          isLoggedIn: () => true,
        ),
      );

      Map<String, dynamic>? openCardExtra;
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
            path: '/xcard/open-card/result',
            builder: (context, state) {
              final extra =
                  state.extra as Map<String, dynamic>? ?? <String, dynamic>{};
              return MSXXCardOpenCardResultPage(
                initialCardNumber: extra['cardNumber']?.toString(),
                initialCardId: (extra['cardId'] ?? extra['id'])?.toString(),
                initialStatus: extra['status']?.toString() ?? 'reviewing',
                initialReason: extra['reason']?.toString() ?? '',
                repository: repo,
              );
            },
          ),
          GoRoute(
            path: '/xcard/simple-bind',
            builder: (context, state) {
              Get.put(MSXXcardSimpleBindController(repository: repo));
              return const MSXSimpleBindCardPage();
            },
          ),
          GoRoute(
            path: '/xcard/open-card',
            builder: (context, state) {
              openCardExtra =
                  state.extra as Map<String, dynamic>? ?? <String, dynamic>{};
              return Scaffold(
                body: Center(
                  child: Text('open_card_target:${openCardExtra?['cardNumber']}'),
                ),
              );
            },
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

      // 1. 首页拉取卡列表后仅以 {'id': 9002} 查询 b2c-auth-status，展示 rejected 横幅
      expect(repo.b2cAuthPayloads, [
        {'id': 9002}
      ]);
      expect(
        find.byKey(const Key('xcard_home_b2c_rejected_banner')),
        findsOneWidget,
      );

      // 2. 点击首页 rejected 横幅 -> 携带 id 跳转 /xcard/open-card/result，结果页同样仅发送 {'id': 9002}
      final rejectedBannerFinder =
          find.byKey(const Key('xcard_home_b2c_rejected_banner'));
      await tester.ensureVisible(rejectedBannerFinder);
      await tester.pumpAndSettle();
      await tester.tap(rejectedBannerFinder);
      await tester.pumpAndSettle();

      expect(find.byType(MSXXCardOpenCardResultPage), findsOneWidget);
      expect(find.text('审核未通过'), findsOneWidget);
      expect(find.text('失败原因：手持证件照不清晰'), findsOneWidget);
      expect(repo.b2cAuthPayloads.last, {'id': 9002});

      // 3. 点击结果页「重新上传材料」 -> 跳转至 /xcard/simple-bind 输入 16 位明文卡号
      await tester.tap(find.byKey(const Key('xcard_result_resubmit_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(MSXSimpleBindCardPage), findsOneWidget);

      // 4. 在 simple-bind 输入 16 位明文卡号并点击确认 -> b2cStatus=rejected 时携带 16 位明文卡号进入 /xcard/open-card
      await tester.enterText(find.byType(TextField), '4096360000007549');
      await tester.pump();
      await tester.tap(
        find.text(
          Lt.of(tester.element(find.byType(MSXSimpleBindCardPage)))
              .xcard_btn_confirm_bind,
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.b2cAuthPayloads.last, {'cardNumber': '4096360000007549'});
      expect(openCardExtra?['cardNumber'], '4096360000007549');
      expect(find.text('open_card_target:4096360000007549'), findsOneWidget);
    });

    testWidgets(
        '审核中页面底部按钮文案为「返回」，点击后弹出中间绑卡路由回到 XCard 首页并刷新展示审核中卡片与横幅',
        (tester) async {
      final repo = _ResultFlowFakeXCardRepository()..b2cStatus = 'reviewing';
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

      router.push('/xcard/bind-card');
      await tester.pumpAndSettle();
      router.push('/xcard/open-card/result');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('审核中'), findsOneWidget);
      expect(find.text('返回'), findsOneWidget);
      expect(find.text('返回Xcard首页'), findsNothing);

      // 模拟提交开卡后后端已在卡列表中生成待处理卡片，审核状态仍为 reviewing
      repo.currentCards = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 188,
          'card_no': '817212 **** 9191',
          'cardNumber': '8172121225629191',
          'status': 'wait_process',
          'amount': '0',
          'level': 'level_silver',
        },
      ];

      await tester.tap(find.byKey(const Key('xcard_result_back_home_btn')));
      await tester.pumpAndSettle();

      expect(find.text('bind_card_intermediate'), findsNothing);
      expect(find.byType(MSXXCardShowCardsWidget), findsOneWidget);
      expect(xCardCtrl.cardList.length, 1);
      expect(xCardCtrl.activeCardB2cStatus.value, 'reviewing');
      expect(
        find.byKey(const Key('xcard_home_b2c_reviewing_banner')),
        findsOneWidget,
      );

      xCardCtrl.onClose();
    });

    testWidgets(
        '无回退栈直达结果页（router.go）或已有旧横幅状态时，点击「返回」同样导航回 XCard 首页并清理旧横幅刷新最新状态',
        (tester) async {
      final repo = _ResultFlowFakeXCardRepository()
        ..b2cStatus = 'passed'
        ..currentCards = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 288,
            'card_no': '817212 **** 2888',
            'cardNumber': '8172121225622888',
            'status': 'normal',
            'amount': '50',
            'level': 'level_silver',
          },
        ];
      final xCardCtrl = Get.put(
        MSXXcardController(
          repository: repo,
          isLoggedIn: () => true,
        ),
      );
      // 模拟此前残留旧的 rejected 横幅状态
      xCardCtrl.activeCardB2cStatus.value = 'rejected';
      xCardCtrl.activeCardB2cReason.value = '旧原因';

      final router = GoRouter(
        initialLocation: '/xcard/open-card/result',
        routes: <RouteBase>[
          GoRoute(
            path: '/',
            builder: (context, state) => MSXXcardMainPage(
              showBackIcon: false,
              controller: xCardCtrl,
            ),
          ),
          GoRoute(
            path: '/xcard/open-card/result',
            builder: (context, state) => MSXXCardOpenCardResultPage(
              initialCardNumber: '8172121225622888',
              initialStatus: 'approved',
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

      expect(router.canPop(), isFalse);
      expect(find.text('审核通过'), findsOneWidget);
      expect(find.text('返回'), findsOneWidget);

      await tester.tap(find.byKey(const Key('xcard_result_back_home_btn')));
      await tester.pumpAndSettle();

      expect(find.byType(MSXXcardMainPage), findsOneWidget);
      expect(find.byType(MSXXCardShowCardsWidget), findsOneWidget);
      expect(xCardCtrl.activeCardB2cStatus.value, 'passed');
      expect(
        find.byKey(const Key('xcard_home_b2c_rejected_banner')),
        findsNothing,
      );
    });
  });
}
