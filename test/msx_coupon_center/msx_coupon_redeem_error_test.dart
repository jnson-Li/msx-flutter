import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_my_coupon_page.dart';
import 'package:msx/msx_coupon_center/msx_dialog/msx_coupon_center_dialog.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_center_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_center_coupon_widget.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart'
    as futures_account;
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final previousKey = Global.navigatorKey;
    final previousOpen = futures_account.hasOpen;
    final previousCheck = couponRedeemKycCheckOverride;
    final user = MSXUserInfoCase();
    final previousUser = user.getUserInfoCase;
    Global.navigatorKey = GlobalKey<NavigatorState>();
    futures_account.hasOpen = true;
    couponRedeemKycCheckOverride = (_) async => true;
    user.setUserInfoCase =
        MSXUserInfoModel(userId: 1, token: 'fixture-session');
    addTearDown(() {
      Global.navigatorKey = previousKey;
      futures_account.hasOpen = previousOpen;
      couponRedeemKycCheckOverride = previousCheck;
      user.setUserInfoCase = previousUser;
    });
  });

  void testRedemptionFailure(
    String name, {
    String? messageCode,
    required String message,
    bool showTransferDialog = false,
  }) {
    testWidgets(name, (tester) async {
      final request = MSXRequest();
      final previousHost = request.host;
      request.host = 'coupon.test';
      var exchanges = 0;
      final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
        expect(options.method, 'POST');
        expect(options.uri.path, '/ex/act/welfare/use-bonus/coupon-fixture');
        exchanges++;
        if (messageCode == null) {
          handler.reject(DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          ));
          return;
        }
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'rc': 1, 'mc': messageCode, 'ma': <String>[]},
        ));
      });
      request.dioForTesting.interceptors.insert(0, interceptor);
      addTearDown(() {
        request.dioForTesting.interceptors.remove(interceptor);
        request.host = previousHost;
      });

      var refreshes = 0;
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          navigatorKey: Global.navigatorKey,
          builder: EasyLoading.init(),
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: MSXCouponCenterMyCouponPage(
              status: MSXCouponCenterCouponStatus.active,
              repository: _PendingCouponRepository(),
              onRefresh: (_) => refreshes++,
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      final coupon = find.byType(MSXCouponCenterCouponWidget);
      final l10n = Lt.of(tester.element(coupon));
      await tester.tap(find.text(l10n.go_redeem));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.redeem_now));
      await tester.pumpAndSettle();

      expect(exchanges, 1);
      expect(refreshes, 0);
      expect(coupon, findsOneWidget);
      expect(find.text(l10n.redemption_successful), findsNothing);
      expect(find.text(message), findsOneWidget);
      expect(find.byType(Dialog),
          showTransferDialog ? findsOneWidget : findsNothing);
      if (showTransferDialog) {
        expect(find.text(l10n.transfer_now), findsOneWidget);
      }
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testRedemptionFailure('待兑换接口返回已知错误码时显示本地化 Toast',
      messageCode: 'welfare_coupon_not_exist', message: '体验金券不存在');
  testRedemptionFailure('待兑换接口返回未知错误码时显示通用失败 Toast',
      messageCode: 'unknown-coupon/error', message: '兑换失败');
  testRedemptionFailure('待兑换接口未提供错误码时显示通用失败 Toast',
      messageCode: '', message: '兑换失败');
  testRedemptionFailure('待兑换请求连接失败时显示通用失败 Toast', message: '兑换失败');
  testRedemptionFailure('待兑换余额不足时显示原划转弹窗',
      messageCode: insufficientCapital,
      message: '合约帐户自有资金余额不足10 USDT',
      showTransferDialog: true);

  for (final replacing in [false, true]) {
    testWidgets('切换账号后关闭旧兑换弹窗且不提交兑换，替换=$replacing', (tester) async {
      final request = MSXRequest();
      var submissions = 0;
      final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
        submissions++;
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'code': 200, 'data': true},
        ));
      });
      request.dioForTesting.interceptors.insert(0, interceptor);
      addTearDown(() => request.dioForTesting.interceptors.remove(interceptor));

      late BuildContext pageContext;
      await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          navigatorKey: Global.navigatorKey,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: Builder(builder: (context) {
            pageContext = context;
            return const SizedBox.shrink();
          })),
        ),
      ));
      await tester.pumpAndSettle();
      final l10n = Lt.of(pageContext);
      final String action;
      if (replacing) {
        action = l10n.confirm_removal;
        showWelfareCouponExchangeResult(
          pageContext,
          action,
          'coupon-fixture',
          inconsistentDeductionRatioAndExistenceBonus,
          '',
          null,
          'USDT',
          () => fail('旧会话不应刷新列表'),
          MSXCouponContractScope.crypto,
        );
      } else {
        action = l10n.redeem_now;
        await showRedemptionInstructionsDialog(
          context: pageContext,
          couponDistributeRecordId: 'coupon-fixture',
          onRefresh: () => fail('旧会话不应刷新列表'),
        );
      }
      await tester.pumpAndSettle();
      expect(find.text(action), findsOneWidget);

      MSXUserInfoCase().setUserInfoCase =
          MSXUserInfoModel(userId: 2, token: 'fixture-new-session');
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();

      expect(submissions, 0);
      expect(find.text(action), findsNothing);
    });
  }
}

class _PendingCouponRepository extends MSXCouponCenterRepository {
  @override
  Future<MSXCouponCenterCouponPaging?> welfareUserCoupon({
    MSXCouponCenterCouponStatus? status,
    MSXCouponContractScope? contractScope,
    String? id,
    String direction = 'NEXT',
    int limit = 10,
  }) async =>
      MSXCouponCenterCouponPaging(hasNext: false, items: [
        MSXCouponCenterCouponModel.fromJson({
          'couponDistributeRecordId': 'coupon-fixture',
          'couponType': 'FUTURE_BONUS',
          'userCouponStatus': 'ACTIVE',
          'currency': 'USDT',
          'balanceLowerLimit': '10',
        }),
      ]);
}
