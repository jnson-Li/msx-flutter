import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_main_center_setting_widget.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:visibility_detector/visibility_detector.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
    // 立即派发可见性回调，避免测试结束时残留定时器
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });

  /// 以中文环境渲染邀请卡片
  Future<void> pumpCard(WidgetTester tester, MSXProfileInfo info) async {
    tester.view.physicalSize = const Size(780, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: MSXMainCenterSettingWidget(
                profileInfo: info,
                callback: () {},
                isShow: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  // 普通用户与合伙人共用此卡片，操作区域均只保留铺满宽度的邀请好友入口。
  for (final isPartner in [false, true]) {
    testWidgets('isPartner=$isPartner 时无二维码入口且邀请好友仍打开分享弹窗', (tester) async {
      await pumpCard(
        tester,
        MSXProfileInfo.fromJson({
          'isPartner': isPartner,
          'inviteCode': 'TESTCODE',
        }),
      );

      final actions = find.byKey(const Key('invitation_friend'));
      final inviteButton = find.descendant(
        of: actions,
        matching: find.byType(MSXRoundedButton),
      );
      expect(inviteButton, findsOneWidget);
      expect(find.descendant(of: actions, matching: find.byType(SvgPicture)),
          findsNothing);
      expect(tester.getSize(inviteButton).width, tester.getSize(actions).width);
      expect(find.text('TESTCODE'), findsOneWidget);

      await tester.tap(inviteButton);
      await tester.pumpAndSettle();
      expect(find.byType(MSXAppShareWidget), findsOneWidget);
      expect(
          tester.widget<MSXAppShareWidget>(find.byType(MSXAppShareWidget)).otherCode,
          isNull);
      expect(tester.takeException(), isNull);
    });
  }

  group('邀请卡片返佣比例区域', () {
    testWidgets('普通用户按合约在上、现货在下展示我的/好友返佣', (tester) async {
      await pumpCard(
        tester,
        MSXProfileInfo.fromJson({
          'isPartner': false,
          'inviteCode': 'TYWE9GF',
          'futureSelfCommissionRate': 1,
          'futureInviteeCommissionRate': 0,
          'spotSelfCommissionRate': 0.2115,
          'spotInviteeCommissionRate': 0.7885,
        }),
      );

      expect(find.text('我的返佣 (合约)'), findsOneWidget);
      expect(find.text('好友返佣 (合约)'), findsOneWidget);
      expect(find.text('我的返佣 (现货)'), findsOneWidget);
      expect(find.text('好友返佣 (现货)'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('21.15%'), findsOneWidget);
      expect(find.text('78.85%'), findsOneWidget);

      // 合约行位于现货行上方，我的在左、好友在右
      final futureSelf = tester.getTopLeft(find.text('我的返佣 (合约)'));
      final spotSelf = tester.getTopLeft(find.text('我的返佣 (现货)'));
      final futureFriend = tester.getTopRight(find.text('好友返佣 (合约)'));
      expect(futureSelf.dy, lessThan(spotSelf.dy));
      expect(futureSelf.dx, lessThan(futureFriend.dx));
      expect(tester.takeException(), isNull);
    });

    testWidgets('合伙人同样展示四项，取值来自合伙人返佣字段', (tester) async {
      await pumpCard(
        tester,
        MSXProfileInfo.fromJson({
          'isPartner': true,
          'inviteCode': 'TYWE9GF',
          'partnerFutureSelfCommissionRate': 0.25,
          'partnerFutureInviteeCommissionRate': 0.15,
          'partnerSpotSelfCommissionRate': 0.2,
          'partnerSpotInviteeCommissionRate': 0.1,
        }),
      );

      expect(find.text('我的返佣 (合约)'), findsOneWidget);
      expect(find.text('好友返佣 (现货)'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
      expect(find.text('15%'), findsOneWidget);
      expect(find.text('20%'), findsOneWidget);
      expect(find.text('10%'), findsOneWidget);
    });

    testWidgets('点击标签弹出对应说明，标题与标签一致', (tester) async {
      await pumpCard(
        tester,
        MSXProfileInfo.fromJson({'futureSelfCommissionRate': 0.3}),
      );

      await tester.tap(find.text('我的返佣 (合约)'));
      await tester.pumpAndSettle();

      expect(find.text('我的返佣 (合约)'), findsNWidgets(2));
      expect(find.text('您收到的合约返佣=受邀人合约交易手续费*我的合约返佣比例'), findsOneWidget);
    });
  });
}
