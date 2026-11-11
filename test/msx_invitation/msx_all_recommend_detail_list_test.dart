import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_all_recommend_detail_list.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_edit_remark_dialog.dart';

/// 记录设为默认请求，隔离真实网络
class _FakeInvitationRepository implements MSXInvitationRepository {
  final List<num?> setDefaultCalls = [];
  Object? error;

  @override
  Future setDefault(num? id) async {
    setDefaultCalls.add(id);
    if (error != null) throw error!;
    return {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeInvitationRepository repository;
  late int refreshCount;

  setUp(() async {
    await Lokalise.initMock();
    repository = _FakeInvitationRepository();
    refreshCount = 0;
  });

  final items = [
    MSXInviteCodeListItemModel.fromJson({
      'id': 1,
      'inviteCode': 'URTLL9',
      'isDefault': true,
      'inviteNum': 0,
      'futureSelfCommissionRate': 0.3,
      'spotSelfCommissionRate': 0,
      'futureInviteeCommissionRate': 0.7,
      'spotInviteeCommissionRate': 1,
    }),
    MSXInviteCodeListItemModel.fromJson({
      'id': 2,
      'inviteCode': 'APOKG3',
      'isDefault': false,
      'remark': 'TUPI',
      'inviteNum': 3,
      'selfCommissionRate': 0.2,
      'inviteeCommissionRate': 0.8,
    }),
  ];

  Future<void> pumpList(WidgetTester tester) async {
    tester.view.physicalSize = const Size(780, 1800);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
          body: MSXAllRecommendDetailList(
            list: items,
            callback: () => refreshCount++,
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('更改方案配置列表卡片', () {
    testWidgets('每张卡片展示我的/好友返佣的合约/现货比例', (tester) async {
      await pumpList(tester);

      expect(find.text('我的返佣 (合约/现货)'), findsNWidgets(2));
      expect(find.text('好友返佣 (合约/现货)'), findsNWidgets(2));
      expect(find.text('30%/0%'), findsOneWidget);
      expect(find.text('70%/100%'), findsOneWidget);
      // 旧数据未下发独立份额时回退统一份额
      expect(find.text('20%/20%'), findsOneWidget);
      expect(find.text('80%/80%'), findsOneWidget);
      // 我的返佣行位于好友返佣行上方
      expect(tester.getTopLeft(find.text('我的返佣 (合约/现货)').first).dy,
          lessThan(tester.getTopLeft(find.text('好友返佣 (合约/现货)').first).dy));
      expect(find.text('默认'), findsOneWidget);
      expect(find.text('设为默认'), findsOneWidget);
      expect(find.text('TUPI'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('设为默认成功后提交对应 id 并通知外层刷新', (tester) async {
      await pumpList(tester);

      await tester.tap(find.text('设为默认'));
      await tester.pump();

      expect(repository.setDefaultCalls, [2]);
      expect(refreshCount, 1);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('设为默认失败时不刷新，也不抛出未处理异常', (tester) async {
      repository.error = Exception('network');
      await pumpList(tester);

      await tester.tap(find.text('设为默认'));
      await tester.pump();

      expect(repository.setDefaultCalls, [2]);
      expect(refreshCount, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('默认方案的标签不可点击，不会重复提交', (tester) async {
      await pumpList(tester);

      await tester.tap(find.text('默认'));
      await tester.pump();

      expect(repository.setDefaultCalls, isEmpty);
    });

    testWidgets('备注弹窗未保存直接关闭（返回 null）时不刷新也不抛异常', (tester) async {
      await pumpList(tester);

      // 每张卡片图标顺序：复制邀请码、复制链接、编辑备注、邀请好友；第 3 个即首张卡片的编辑备注
      await tester.tap(find.byType(SvgPicture).at(2));
      await tester.pumpAndSettle();
      expect(find.byType(MSXEditRemarkDialog), findsOneWidget);

      Navigator.of(tester.element(find.byType(MSXEditRemarkDialog))).pop();
      await tester.pumpAndSettle();

      expect(find.byType(MSXEditRemarkDialog), findsNothing);
      expect(refreshCount, 0);
      expect(tester.takeException(), isNull);
    });
  });
}
