import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_share_widget.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_share.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_chart_share_widget.dart';
import 'package:msx/msx_news_point/views/widgets/msx_news_point_share_bottom_sheet.dart';
import 'package:msx/msx_wallets/msx_wallets_save_address_qr.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';

const _url = 'https://example.com/share?ref=TEST123';
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

MSXJCFuturesShareModel _bean() => MSXJCFuturesShareModel(
      positionSide: 'LONG',
      positionSideLabel: '做多',
      floatRealised: Decimal.parse('129.12'),
      rawRoi: Decimal.parse('18.52'),
      title: 'AAPLUSDT',
      futureType: '永续',
      leverage: 20,
      futuresRoiValue: '18.52%',
      value: '+129.12',
      buySymble: 'USDT',
      openPrice: '350',
      titleLabelName: '最新价格',
      newPriceText: '351',
      inviteCode: 'TEST123',
      inviteCodeImage: _url,
      symbol: 'AAPLUSDT',
      qrAddress: _url,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  const analytics = MethodChannel('sensors_analytics_flutter_plugin');
  const connectivity =
      MethodChannel('dev.fluttercommunity.plus/connectivity_status');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory directory;
  MethodCall? submitted;

  setUp(() async {
    await Lokalise.initMock();
    directory = Directory.systemTemp.createTempSync('msx-more-share-');
    submitted = null;
    messenger.setMockMethodCallHandler(paths, (_) async => directory.path);
    messenger.setMockMethodCallHandler(analytics, (_) async => null);
    messenger.setMockMethodCallHandler(connectivity, (_) async => null);
    messenger.setMockMethodCallHandler(channel, (call) async {
      submitted ??= call;
      return '';
    });
  });
  tearDown(() {
    for (final channel in [channel, paths, analytics, connectivity]) {
      messenger.setMockMethodCallHandler(channel, null);
    }
    directory.deleteSync(recursive: true);
    isBottomSheetOpen = false;
  });

  Future<bool> shareImage(
      {required BuildContext context,
      required Uint8List bytes,
      String? text}) async {
    submitted = MethodCall('image', {'bytes': bytes, 'text': text});
    return true;
  }

  // 保留真实弹层和关闭时序；注入截图与系统分享依赖，断言真实按钮提交的内容。
  Future<void> open(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
      navigatorKey: Global.navigatorKey,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => child,
                    ),
                    child: const Text('open'),
                  ))),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<MethodCall> more(WidgetTester tester) async {
    final bar = tester.widget<MSXShareBottomActionWidget>(
        find.byType(MSXShareBottomActionWidget));
    bar.actions.last.onTap();
    for (var i = 0; i < 30 && submitted == null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(submitted, isNotNull, reason: '更多必须调用系统分享依赖');
    final result = submitted!;

    return result;
  }

  final entries = <String, Widget Function()>{
    '邀请返佣': () => MSXAppShareWidget(
        otherCode: 'TEST123',
        moreImageCapture: () async => _png,
        moreImageShare: shareImage),
    '合伙人返佣': () => MSXAppShareWidget(
          otherCode: 'TEST123',
          moreImageCapture: () async => _png,
          moreImageShare: shareImage,
          isPartner: true,
          shareConfig:
              MSXShareConfigItem(lang: 'zh', content: '合伙人专属文案', posterUrl: ''),
        ),
    'K线': () => MSXKlineChartShareWidget(
        chartImage: _png,
        moreImageCapture: () async => _png,
        moreImageShare: shareImage,
        inviteCodeLoader: () async => 'TEST123'),
    'Launchpad': () => MSXLaunchpadShareWidget(
        id: 12345,
        otherCode: 'TEST123',
        moreImageCapture: () async => _png,
        moreImageShare: shareImage),
    '持仓': () => MSXFuturesSharePage(
        MSXFuturesShareType.position, _bean(), '2026-11-17 10:00', '349', null,
        isCopyTrade: false,
        moreImageCapture: () async => _png,
        moreImageShare: shareImage),
    '历史持仓': () => MSXFuturesSharePage(
        MSXFuturesShareType.history, _bean(), '2026-11-17 10:00', '349', null,
        isCopyTrade: false,
        moreImageCapture: () async => _png,
        moreImageShare: shareImage),
  };
  for (final entry in entries.entries) {
    testWidgets('${entry.key} 更多发送图片、原有文案和链接', (tester) async {
      await open(tester, entry.value());
      final call = await more(tester);
      expect(call.method, 'image');
      final args = call.arguments as Map;
      expect(args['bytes'], _png);
      final text = args['text'] as String;
      expect(text, contains('TEST123'));
      expect(text, contains('https://'));
      if (entry.key == '合伙人返佣') expect(text, contains('合伙人专属文案'));
      if (entry.key.contains('持仓')) expect(text, contains(_url));
      if (entry.key == 'Launchpad') expect(text, contains('12345'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('K线无邀请码时仍分享图片和不带空ref的注册链接', (tester) async {
    await open(
        tester,
        MSXKlineChartShareWidget(
          chartImage: _png,
          inviteCodeLoader: () async => null,
          moreImageCapture: () async => _png,
          moreImageShare: shareImage,
        ));
    final call = await more(tester);
    expect(call.arguments['bytes'], _png);
    expect(call.arguments['text'], contains('https://'));
    expect(call.arguments['text'], isNot(contains('ref=')));
  });

  testWidgets('截图为空时不关闭弹窗且不发起系统分享', (tester) async {
    await open(
        tester,
        MSXAppShareWidget(
          otherCode: 'TEST123',
          moreImageCapture: () async => null,
          moreImageShare: shareImage,
        ));
    tester
        .widget<MSXShareBottomActionWidget>(
            find.byType(MSXShareBottomActionWidget))
        .actions
        .last
        .onTap();
    await tester.pumpAndSettle();
    expect(submitted, isNull);
    expect(find.byType(MSXAppShareWidget), findsOneWidget);
  });

  testWidgets('等待邀请码时关闭K线弹窗，不再截图或调起系统分享', (tester) async {
    final invite = Completer<String?>();
    var captures = 0;
    await open(
        tester,
        MSXKlineChartShareWidget(
          chartImage: _png,
          inviteCodeLoader: () => invite.future,
          moreImageCapture: () async {
            captures++;
            return _png;
          },
          moreImageShare: shareImage,
        ));
    tester
        .widget<MSXShareBottomActionWidget>(
            find.byType(MSXShareBottomActionWidget))
        .actions
        .last
        .onTap();
    await tester.pump();
    Global.navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    invite.complete('TEST123');
    await tester.pumpAndSettle();
    expect(captures, 0);
    expect(submitted, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('麦点文章 更多仅发送文案和链接，不生成图片', (tester) async {
    await open(
        tester,
        const MSXNewsPointShareBottomSheet(
            articleId: 123,
            customUrl: _url,
            customSlogan: '阅读文章',
            inviteCode: 'TEST123'));
    final call = await more(tester);
    expect(call.method, 'share');
    final args = call.arguments as Map;
    expect(args['text'], '阅读文章\n$_url');
    expect(args.containsKey('paths'), isFalse);
    expect(directory.listSync(), isEmpty);
  });

  testWidgets('充值地址 更多发送海报和地址，不改动直达社交App', (tester) async {
    await open(
        tester,
        MSXWalletsSaveAddressQr(
            moreImageCapture: () async => _png,
            moreImageShare: shareImage,
            coin: 'USDT',
            name: 'USDT',
            chain: 'TRON',
            memo: '',
            address: 'TEST_DEPOSIT_ADDRESS',
            coinUrl: ''));
    final call = await more(tester);
    expect(call.method, 'image');
    expect(call.arguments['text'], 'TEST_DEPOSIT_ADDRESS');
  });
}
