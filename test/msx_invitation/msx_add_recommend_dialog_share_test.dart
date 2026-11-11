import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder_invitation.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_setting/msx_add_recommend_dialog.dart';

/// 记录新增邀请码的提交参数，隔离真实网络
class _FakeInvitationRepository implements MSXInvitationRepository {
  final List<Map<String, Decimal>> dualCalls = [];
  final List<Map<String, Decimal>> partnerCalls = [];
  Object? error;

  /// 合伙人可分配上限，默认现货 30%、合约 45%
  MSXCommissionLimit? limit = MSXCommissionLimit(
      spotMaxCommissionRate: '0.3', futureMaxCommissionRate: '0.45');
  Object? limitError;
  int limitCalls = 0;

  @override
  Future<MSXCommissionLimit?> getCommissionLimit() async {
    limitCalls++;
    if (limitError != null) throw limitError!;
    return limit;
  }

  /// 设置后请求挂起，直到测试手动完成，用于验证提交中的重复点击
  Completer<void>? pending;

  @override
  Future addInviteCode({
    required Decimal spotSelfCommissionRate,
    required Decimal futureSelfCommissionRate,
  }) async {
    dualCalls.add({
      'spot': spotSelfCommissionRate,
      'future': futureSelfCommissionRate,
    });
    if (pending != null) await pending!.future;
    if (error != null) throw error!;
    return {};
  }

  @override
  Future addPartnerInviteCode({
    required Decimal spotCommissionRate,
    required Decimal spotSelfCommissionRate,
    required Decimal futureCommissionRate,
    required Decimal futureSelfCommissionRate,
  }) async {
    partnerCalls.add({
      'spotTotal': spotCommissionRate,
      'spotSelf': spotSelfCommissionRate,
      'futureTotal': futureCommissionRate,
      'futureSelf': futureSelfCommissionRate,
    });
    if (error != null) throw error!;
    return {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeInvitationRepository repository;

  setUp(() async {
    await Lokalise.initMock();
    repository = _FakeInvitationRepository();
  });

  Future<void> pumpDialog(
    WidgetTester tester, {
    num? future,
    num? spot,
    bool isPartner = false,
    num? partnerFuture,
    num? partnerSpot,
    double? spotBase = 0.3,
    double? futureBase = 0.45,
  }) async {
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
          body: MSXAddRecommendCodeDialog(
            initialFutureSelfRate: future,
            initialSpotSelfRate: spot,
            spotCommissionRate: spotBase,
            futureCommissionRate: futureBase,
            isPartner: isPartner,
            partnerFutureSelfRate: partnerFuture,
            partnerSpotSelfRate: partnerSpot,
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pump();
    // 合伙人弹窗异步加载可分配上限，再 pump 一帧刷新
    await tester.pump();
  }

  /// 模拟拖动第 [index] 个滑块到 [percent]%（滑块回调为整数百分比）
  Future<void> slideTo(WidgetTester tester, int index, int percent) async {
    final slider = tester.widget<MSXJCDiamondNodeSlisderInvitation>(
        find.byType(MSXJCDiamondNodeSlisderInvitation).at(index));
    slider.valueChanged(percent);
    await tester.pump();
  }

  group('新建邀请方案 合约/现货双份额', () {
    testWidgets('普通用户展示合约在上、现货在下两组滑块，好友份额 = 1 - 我的', (tester) async {
      await pumpDialog(tester, future: 0.4, spot: 0.2115);

      expect(find.byType(MSXJCDiamondNodeSlisderInvitation), findsNWidgets(2));
      final futureTitle = tester.getTopLeft(find.text('合约返佣比例'));
      final spotTitle = tester.getTopLeft(find.text('现货返佣比例'));
      expect(futureTitle.dy, lessThan(spotTitle.dy));
      expect(find.text('我的返佣'), findsNWidgets(2));
      expect(find.text('好友返佣'), findsNWidgets(2));
      expect(find.text('40%'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('21.15%'), findsOneWidget);
      expect(find.text('78.85%'), findsOneWidget);
      expect(find.text('确认'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('拖动后确认，成对提交两产品份额且各自独立', (tester) async {
      await pumpDialog(tester, future: 0.4, spot: 0.2115);

      await slideTo(tester, 0, 75);
      await slideTo(tester, 1, 0);
      expect(find.text('75%'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);

      await tester.tap(find.text('确认'));
      await tester.pump();

      expect(repository.dualCalls, [
        {'spot': Decimal.zero, 'future': Decimal.parse('0.75')},
      ]);
      expect(repository.partnerCalls, isEmpty);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('未拖动时按原份额提交，不经 double 丢失精度', (tester) async {
      await pumpDialog(tester, future: 0.216, spot: 0.2115);

      await tester.tap(find.text('确认'));
      await tester.pump();

      expect(repository.dualCalls.single['future'], Decimal.parse('0.216'));
      expect(repository.dualCalls.single['spot'], Decimal.parse('0.2115'));
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('无模板时两产品份额默认 0%，好友 100%', (tester) async {
      await pumpDialog(tester);

      expect(find.text('0%'), findsNWidgets(2));
      expect(find.text('100%'), findsNWidgets(2));
    });

    testWidgets('提交中重复点击只发一次，失败后可再次提交', (tester) async {
      repository.error = Exception('network');
      repository.pending = Completer<void>();
      await pumpDialog(tester, future: 0.5, spot: 0.5);

      await tester.tap(find.text('确认'));
      await tester.pump();
      await tester.tap(find.text('确认'));
      await tester.pump();
      expect(repository.dualCalls.length, 1);

      // 请求失败后恢复可提交状态，弹窗保持打开
      repository.pending!.complete();
      await tester.pump();
      expect(find.text('确认'), findsOneWidget);

      repository.pending = null;
      await tester.tap(find.text('确认'));
      await tester.pump();
      expect(repository.dualCalls.length, 2);
    });

    testWidgets('合伙人同样展示两组滑块，默认份额由本人实际返佣率 / 总率反推', (tester) async {
      // 合约总率 45%、本人 18% → 份额 40%；现货总率 30%、本人 0 → 份额 0%
      await pumpDialog(tester,
          isPartner: true, partnerFuture: 0.18, partnerSpot: 0);

      expect(find.byType(MSXJCDiamondNodeSlisderInvitation), findsNWidgets(2));
      expect(find.text('合约返佣比例'), findsOneWidget);
      expect(find.text('现货返佣比例'), findsOneWidget);
      expect(find.text('40%'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
    });

    testWidgets('合伙人未拖动时原样提交本人实际返佣率与总率', (tester) async {
      await pumpDialog(tester,
          isPartner: true, partnerFuture: 0.18, partnerSpot: 0.1);

      await tester.tap(find.text('确认'));
      await tester.pump();

      expect(repository.partnerCalls, [
        {
          'spotTotal': Decimal.parse('0.3'),
          'spotSelf': Decimal.parse('0.1'),
          'futureTotal': Decimal.parse('0.45'),
          'futureSelf': Decimal.parse('0.18'),
        },
      ]);
      expect(repository.dualCalls, isEmpty);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('合伙人拖动后按 总率 × 份额 提交本人实际返佣率', (tester) async {
      await pumpDialog(tester,
          isPartner: true, partnerFuture: 0.18, partnerSpot: 0.1);

      await slideTo(tester, 0, 50);
      await slideTo(tester, 1, 100);
      await tester.tap(find.text('确认'));
      await tester.pump();

      expect(repository.partnerCalls.single, {
        'spotTotal': Decimal.parse('0.3'),
        'spotSelf': Decimal.parse('0.3'),
        'futureTotal': Decimal.parse('0.45'),
        'futureSelf': Decimal.parse('0.225'),
      });
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('合伙人总率取可分配上限接口，而不是返佣基数', (tester) async {
      repository.limit = MSXCommissionLimit(
          spotMaxCommissionRate: '0.2', futureMaxCommissionRate: '0.4');
      // 返佣基数为 30%/45%，上限为 20%/40%：本人 0.1 → 份额 50% / 25%
      await pumpDialog(tester,
          isPartner: true, partnerFuture: 0.1, partnerSpot: 0.1);

      expect(repository.limitCalls, 1);
      expect(find.text('25%'), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
      expect(find.text('50%'), findsNWidgets(2));

      await slideTo(tester, 0, 100);
      await tester.tap(find.text('确认'));
      await tester.pump();

      expect(repository.partnerCalls.single, {
        'spotTotal': Decimal.parse('0.2'),
        'spotSelf': Decimal.parse('0.1'),
        'futureTotal': Decimal.parse('0.4'),
        'futureSelf': Decimal.parse('0.4'),
      });
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('合伙人上限加载失败时禁止拖动与提交', (tester) async {
      repository.limitError = Exception('network');
      await pumpDialog(tester,
          isPartner: true, partnerFuture: 0.18, partnerSpot: 0.1);

      await slideTo(tester, 0, 50);
      await tester.tap(find.text('确认'));
      await tester.pump();

      expect(find.text('50%'), findsNothing);
      expect(repository.partnerCalls, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('合伙人上限缺失或超出 (0,1] 时禁止提交', (tester) async {
      // 「30」疑似百分比格式，按非法处理，避免以 3000% 提交
      repository.limit = MSXCommissionLimit(
          spotMaxCommissionRate: '30', futureMaxCommissionRate: null);
      await pumpDialog(tester,
          isPartner: true, partnerFuture: 0.18, partnerSpot: 0.1);

      await tester.tap(find.text('确认'));
      await tester.pump();

      expect(repository.partnerCalls, isEmpty);
    });

    testWidgets('普通用户不请求可分配上限', (tester) async {
      await pumpDialog(tester, future: 0.4, spot: 0.2);

      expect(repository.limitCalls, 0);
    });

    testWidgets('showAddDialog 以最近邀请码的双份额作为默认值', (tester) async {
      final template = MSXInviteCodeListItemModel.fromJson({
        'selfCommissionRate': 0.3,
        'futureSelfCommissionRate': 0.8,
      });
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAddDialog(context, template),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      // 合约取独立份额 80%/20%，现货回退旧统一份额 30%/70%
      expect(find.text('80%'), findsOneWidget);
      expect(find.text('20%'), findsOneWidget);
      expect(find.text('30%'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);
    });
  });
}
