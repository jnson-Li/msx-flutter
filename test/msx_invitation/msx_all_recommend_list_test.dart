import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_all_recommend_list.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  Future<void> pumpList(
      WidgetTester tester, List<MSXInviteCodeListItemModel?> list,
      {bool isPartner = false}) async {
    tester.view.physicalSize = const Size(780, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
            body: MSXAllRecommendList(list: list, isPartner: isPartner)),
      ),
    );
    await tester.pump();
  }

  group('佣金方案配置列表卡片', () {
    testWidgets('首行展示邀请码与备注，下方展示我的/好友的合约/现货比例', (tester) async {
      await pumpList(tester, [
        MSXInviteCodeListItemModel.fromJson({
          'inviteCode': 'URTLL9',
          'remark': '私域流量邀请方案',
          'isDefault': true,
          'futureSelfCommissionRate': 0.5,
          'spotSelfCommissionRate': 0.3,
          'futureInviteeCommissionRate': 0.5,
          'spotInviteeCommissionRate': 0.7,
        }),
      ]);

      expect(find.text('URTLL9'), findsOneWidget);
      expect(find.text('私域流量邀请方案'), findsOneWidget);
      expect(find.text('我的 (合约/现货)'), findsOneWidget);
      expect(find.text('好友 (合约/现货)'), findsOneWidget);
      expect(find.text('50%/30%'), findsOneWidget);
      expect(find.text('50%/70%'), findsOneWidget);
      // 默认方案显示选中角标
      expect(find.byIcon(Icons.check), findsOneWidget);

      // 备注与邀请码同一行且靠右，我的比例行位于好友比例行上方
      final code = tester.getCenter(find.text('URTLL9'));
      final remark = tester.getCenter(find.text('私域流量邀请方案'));
      expect(remark.dy, moreOrLessEquals(code.dy, epsilon: 4));
      expect(remark.dx, greaterThan(code.dx));
      expect(tester.getTopLeft(find.text('我的 (合约/现货)')).dy,
          lessThan(tester.getTopLeft(find.text('好友 (合约/现货)')).dy));
      expect(tester.takeException(), isNull);
    });

    testWidgets('非默认方案不显示角标，备注为空时显示 --', (tester) async {
      await pumpList(tester, [
        MSXInviteCodeListItemModel.fromJson({
          'inviteCode': 'APOKG3',
          'remark': '',
          'isDefault': false,
          'selfCommissionRate': 0.2,
          'inviteeCommissionRate': 0.8,
        }),
      ]);

      expect(find.byIcon(Icons.check), findsNothing);
      expect(find.text('--'), findsOneWidget);
      // 旧数据未下发独立份额时两产品均回退统一份额
      expect(find.text('20%/20%'), findsOneWidget);
      expect(find.text('80%/80%'), findsOneWidget);
    });

    testWidgets('合伙人卡片展示 partner* 实际返佣率', (tester) async {
      await pumpList(
        tester,
        [
          MSXInviteCodeListItemModel.fromJson({
            'inviteCode': 'P0001',
            'selfCommissionRate': 0.5,
            'inviteeCommissionRate': 0.5,
            'partnerFutureSelfCommissionRate': 0.25,
            'partnerSpotSelfCommissionRate': 0.2,
            'partnerFutureInviteeCommissionRate': 0.15,
            'partnerSpotInviteeCommissionRate': 0.1,
          }),
        ],
        isPartner: true,
      );

      expect(find.text('25%/20%'), findsOneWidget);
      expect(find.text('15%/10%'), findsOneWidget);
      expect(find.text('50%/50%'), findsNothing);
    });
  });
}
