import 'package:msx/msx_biz/msx_identity_verification/msx_identity_verification_main_v2_page.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_service/msx_kyc_benefits_guard.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_benefits_sheet.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_widget/msx_kyc_benefits_table.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final previewFont = Platform.environment['KYC_PREVIEW_FONT'];
    if (previewFont != null) {
      for (final name in ['Switzer', 'PingFang SC', 'Roboto']) {
        final loader = FontLoader(name)
          ..addFont(File(previewFont)
              .readAsBytes()
              .then((bytes) => ByteData.sublistView(bytes)));
        await loader.load();
      }
    }
    final old = MSXUserInfoCase().getUserInfoCase;
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = old);
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');
  });

  Future<BuildContext> mount(WidgetTester tester, Widget child,
      {Locale locale = const Locale('zh', 'CN')}) async {
    late BuildContext context;
    await tester.pumpWidget(MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
            locale: locale,
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(body: Builder(builder: (value) {
              context = value;
              return child;
            })))));
    await tester.pumpAndSettle();
    return context;
  }

  testWidgets('认证引导文案、取消与确认导航回调', (tester) async {
    final context = await mount(tester, const SizedBox());
    var navigations = 0;
    var result = showKycBenefitsSheet(context, onVerify: () => navigations++);
    await tester.pumpAndSettle();
    expect(find.text('完成身份认证\n解锁完整功能权限'), findsOneWidget);
    expect(find.text('根据合规要求，需先完成实名认证 (KYC)'), findsOneWidget);
    expect(find.text('仅需 1 分钟，即可完成实名认证流程'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    await result;
    expect(navigations, 0);
    result = showKycBenefitsSheet(context, onVerify: () => navigations++);
    await tester.pumpAndSettle();
    await tester.tap(find.text('前往认证'));
    await tester.pumpAndSettle();
    await result;
    expect(navigations, 1);
    expect(find.byType(MSXKycBenefitsSheet), findsNothing);
  });

  testWidgets('权益表包含六类且移除旧法币/C2C类别', (tester) async {
    await mount(tester, const MSXKycBenefitsTable());
    for (final label in [
      '充值',
      '提现',
      '体验金',
      'RWA现货交易',
      'Pre-IPO认购',
      'XCard激活'
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('法币充值'), findsNothing);
    expect(find.text('C2C'), findsNothing);
    expect(tester.widget<Table>(find.byType(Table)).children.length, 7);
    // 十二个图标保持原权限分配，并使用 Figma 的 16px 勾/叉资源。
    final icons =
        tester.widgetList<SvgPicture>(find.byType(SvgPicture)).toList();
    expect(icons.length, 12);
    for (var index = 0; index < icons.length; index++) {
      final asset = icons[index].bytesLoader as SvgAssetLoader;
      expect(
          asset.assetName,
          index.isEven && index >= 4
              ? 'assets/images/icon/kyc_benefit_restricted.svg'
              : 'assets/images/icon/kyc_benefit_allowed.svg');
      expect(icons[index].width, 16);
      expect(icons[index].height, 16);
    }
    // 表头行底部包含 1px 下划线（浅色模式 #EBEDF1）
    final table = tester.widget<Table>(find.byType(Table));
    final headerBorder = (table.children.first.decoration as BoxDecoration?)
        ?.border as Border?;
    expect(headerBorder?.bottom.width, 1);
    expect(headerBorder?.bottom.color, const Color(0xFFEBEDF1));
  });

  testWidgets('实名引导显示前通知业务结束等待', (tester) async {
    final context = await mount(tester, const SizedBox());
    final profile = Completer<MSXUserInfoModel?>();
    var beforeVerificationCalls = 0;
    bool? hostRouteWasCurrent;
    final pending = ensureKycBenefit(
      context,
      MSXKycBenefit.couponRedeem,
      policy: MSXKycBenefitsPolicy(fetchProfile: () => profile.future),
      onBeforeVerification: () {
        hostRouteWasCurrent = ModalRoute.isCurrentOf(context);
        beforeVerificationCalls++;
      },
    );
    expect(beforeVerificationCalls, 0);
    profile.complete(MSXUserInfoModel(authLevel: 1));
    await tester.pumpAndSettle();

    expect(beforeVerificationCalls, 1);
    expect(hostRouteWasCurrent, isTrue);
    expect(find.byType(MSXKycBenefitsSheet), findsOneWidget);
    await tester.tap(find.text(Lt.of(context).cancel));
    await tester.pumpAndSettle();
    expect(await pending, isFalse);
  });

  testWidgets('认证通过放行，未登录不请求资料；退出/换账号丢弃迟到结果', (tester) async {
    final context = await mount(tester, const SizedBox());
    final profile = Completer<MSXUserInfoModel?>();
    final pending = ensureKycBenefit(context, MSXKycBenefit.rwaSpot,
        policy: MSXKycBenefitsPolicy(fetchProfile: () => profile.future));
    // 同一入口重复点击不共享放行结果。
    expect(await ensureKycBenefit(context, MSXKycBenefit.rwaSpot), isFalse);
    MSXUserInfoCase().setUserInfoCase = null;
    profile.complete(MSXUserInfoModel(authLevel: 2));
    expect(await pending, isFalse);
    var calls = 0;
    final approved = MSXKycBenefitsPolicy(fetchProfile: () async {
      calls++;
      return MSXUserInfoModel(authLevel: 2);
    });
    expect(
        await ensureKycBenefit(context, MSXKycBenefit.rwaSpot,
            policy: approved),
        isFalse);
    expect(calls, 0);
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture-2');
    expect(
        await ensureKycBenefit(context, MSXKycBenefit.rwaSpot,
            policy: approved),
        isTrue);
    final switched = Completer<MSXUserInfoModel?>();
    final next = ensureKycBenefit(context, MSXKycBenefit.xcardActivation,
        policy: MSXKycBenefitsPolicy(fetchProfile: () => switched.future));
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture-3');
    switched.complete(MSXUserInfoModel(authLevel: 2));
    expect(await next, isFalse);
  });

  testWidgets('390宽弹框布局可见且无溢出，导出预览供设计对照', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await mount(
        tester,
        const RepaintBoundary(
            key: Key('preview'),
            child:
                ColoredBox(color: Colors.white, child: MSXKycBenefitsSheet())));
    expect(tester.takeException(), isNull);
    final boundary = tester
        .renderObject<RenderRepaintBoundary>(find.byKey(const Key('preview')));
    if (Platform.environment['KYC_PREVIEW_FONT'] == null) return;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('/tmp/msx_kyc_benefits_sheet.png')
          .writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
  });

  // 逐语言核对 ARB、生成后的取值与实际组件，防止缺项时静默回退英文。
  for (final locale in Lt.supportedLocales) {
    testWidgets('$locale 的六项 KYC 文案使用本地翻译且布局无溢出', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final source =
          jsonDecode(File('lib/l10n/intl_$locale.arb').readAsStringSync())
              as Map<String, dynamic>;
      final context = await mount(
          tester,
          const SingleChildScrollView(
              child: Column(
                  children: [MSXKycBenefitsSheet(), MSXKycBenefitsTable()])),
          locale: locale);
      final l10n = Lt.of(context);
      final actual = {
        'kyc_benefits_title': l10n.kyc_benefits_title,
        'kyc_benefits_description': l10n.kyc_benefits_description,
        'kyc_benefits_footer': l10n.kyc_benefits_footer,
        'kyc_benefits_rwa_spot': l10n.kyc_benefits_rwa_spot,
        'kyc_benefits_pre_ipo': l10n.kyc_benefits_pre_ipo,
        'kyc_benefits_xcard': l10n.kyc_benefits_xcard,
      };
      for (final entry in actual.entries) {
        expect(source[entry.key], isA<String>(),
            reason: '$locale ${entry.key}');
        expect((source[entry.key] as String).trim(), isNotEmpty);
        expect(entry.value, source[entry.key], reason: '$locale ${entry.key}');
        expect(find.text(entry.value), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final locale in Lt.supportedLocales) {
    testWidgets('$locale 已认证当前权限与KYC类别一致且全部不限', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final context =
          await mount(tester, const MSXKycBenefitsTable(), locale: locale);
      final l10n = Lt.of(context);
      final expected = [
        l10n.identity_verification_tip7,
        l10n.wallet_withdrawal,
        l10n.home_deposit_future_bonus,
        l10n.kyc_benefits_rwa_spot,
        l10n.kyc_benefits_pre_ipo,
        l10n.kyc_benefits_xcard
      ];
      final tableLabels = tester
          .widgetList<Text>(find.byType(Text))
          .map((widget) => widget.data)
          .where(expected.contains)
          .toList();
      expect(tableLabels, expected);
      await mount(tester, const MSXApprovedWidget(), locale: locale);
      final approvedLabels = tester
          .widgetList<Text>(find.byType(Text))
          .map((widget) => widget.data)
          .where(expected.contains)
          .toList();
      expect(approvedLabels, expected);
      expect(find.text(l10n.kyc_benefits_after_auth), findsOneWidget);
      final allowedIcons = tester
          .widgetList<SvgPicture>(find.byType(SvgPicture))
          .where((widget) =>
              widget.bytesLoader is SvgAssetLoader &&
              (widget.bytesLoader as SvgAssetLoader).assetName ==
                  'assets/images/icon/kyc_benefit_allowed.svg')
          .toList();
      expect(allowedIcons.length, 6);
      expect(find.text(l10n.identity_verification_tip4), findsNothing);
      expect(find.text(l10n.identity_verification_tip8), findsNothing);
      expect(find.text(l10n.c2c_trade), findsNothing);
      expect(find.text(l10n.identity_verification_go_authentication),
          findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
