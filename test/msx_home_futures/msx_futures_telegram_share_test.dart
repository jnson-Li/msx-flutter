import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_share.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';

const _inviteUrl =
    'https://example.com/zh-CN/accounts/register?ref=TEST123&platform=ios';

MSXJCFuturesShareModel _bean({String code = 'TEST123'}) =>
    MSXJCFuturesShareModel(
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
      openPrice: '350.00',
      titleLabelName: '最新价格',
      newPriceText: '351.00',
      inviteCode: code,
      inviteCodeImage: _inviteUrl,
      symbol: 'AAPLUSDT',
      qrAddress: _inviteUrl,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const launcher = MethodChannel('plugins.flutter.io/url_launcher');
  final launched = <Uri>[];
  String? copied;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() async {
    await Lokalise.initMock();
    launched.clear();
    isBottomSheetOpen = false;
    copied = null;
    messenger.setMockMethodCallHandler(launcher, (call) async {
      if (call.method == 'canLaunch') return true;
      if (call.method == 'launch') {
        launched.add(Uri.parse((call.arguments as Map)['url'] as String));
        return true;
      }
      return null;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(launcher, null);
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<void> openSheet(WidgetTester tester, MSXFuturesShareType type,
      MSXJCFuturesShareModel bean) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: Builder(builder: (context) {
          return TextButton(
            onPressed: () => showShareDialog(
              context: context,
              type: type,
              bean: bean,
              shareTime: 1794888000000,
              priceText: '349.00',
            ),
            child: const Text('open'),
          );
        })),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> tapAction(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pump();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  // 保留真实弹层创建及按钮点击链路，检查交给 Telegram 的最终 URL 参数。
  for (final type in [
    MSXFuturesShareType.position,
    MSXFuturesShareType.history
  ]) {
    testWidgets('${type.name} Telegram 文案保留邀请码，注册链接只通过 url 传递一次',
        (tester) async {
      await openSheet(tester, type, _bean());
      await tapAction(tester, 'Telegram');
      final uri = launched.single;
      expect(uri.host, 't.me');
      expect(uri.path, '/share/url');
      expect(uri.queryParameters['url'], _inviteUrl);
      expect(uri.queryParameters['text'], '立即加入MSX\n和我一起开启财富之旅\n邀请码: TEST123');
      final sentText =
          '${uri.queryParameters['url']}\n${uri.queryParameters['text']}';
      expect(
          RegExp(RegExp.escape(_inviteUrl)).allMatches(sentText), hasLength(1));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('无邀请码时 Telegram 不展示空邀请码行且只带一个注册链接', (tester) async {
    await openSheet(tester, MSXFuturesShareType.position, _bean(code: ''));
    await tapAction(tester, 'Telegram');
    expect(launched.single.queryParameters['text'], '立即加入MSX\n和我一起开启财富之旅');
    expect(launched.single.queryParameters['url'], _inviteUrl);
  });

  for (final source in ['inviteCodeImage', 'generated']) {
    testWidgets('二维码链接缺失时 Telegram 沿用 $source 的注册链接且不重复', (tester) async {
      final bean = _bean()..qrAddress = '';
      if (source == 'generated') bean.inviteCodeImage = '';
      final expectedUrl = source == 'generated'
          ? MSXInvitationUtils.getInvitationUrl('TEST123')
          : _inviteUrl;
      await openSheet(tester, MSXFuturesShareType.history, bean);
      await tapAction(tester, 'Telegram');
      expect(launched.single.queryParameters['url'], expectedUrl);
      expect(
          launched.single.queryParameters['text'], isNot(contains('https://')));
    });
  }

  testWidgets('X 和复制继续包含完整的宣传语、邀请码和注册链接', (tester) async {
    await openSheet(tester, MSXFuturesShareType.position, _bean());
    await tapAction(tester, 'X');
    const expected = '立即加入MSX\n和我一起开启财富之旅\n邀请码: TEST123\n$_inviteUrl';
    expect(launched.single.queryParameters['message'], expected);
    await tapAction(tester, '复制');
    expect(copied, expected);
    expect(tester.takeException(), isNull);
  });
}
