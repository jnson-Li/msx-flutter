import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_chart_share_widget.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// 1x1 透明 PNG，仅用于让 Image.memory 正常解码
final _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('zh', 'CN'),
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

/// 读取海报二维码的邀请链接（QrImageView 以链接作为 key）
String _qrData(WidgetTester tester) {
  final qr = tester.widget<QrImageView>(find.byType(QrImageView));
  return (qr.key! as ValueKey<String>).value;
}

void main() {
  setUp(() async => Lokalise.initMock());

  group('loadKlineShareInviteCode', () {
    test('接口返回邀请码时原样返回', () async {
      final code = await loadKlineShareInviteCode(
        fetchProfile: () async => MSXProfileInfo(inviteCode: 'ABC123'),
      );
      expect(code, 'ABC123');
    });

    test('接口返回空数据或空邀请码时返回 null，由调用方拦截分享', () async {
      expect(await loadKlineShareInviteCode(fetchProfile: () async => null),
          isNull);
      expect(
        await loadKlineShareInviteCode(
          fetchProfile: () async => MSXProfileInfo(inviteCode: ''),
        ),
        isNull,
      );
    });

    test('接口抛出异常时返回 null，不向外抛出', () async {
      final code = await loadKlineShareInviteCode(
        fetchProfile: () async => throw Exception('network'),
      );
      expect(code, isNull);
    });

    test('接口超时时返回 null', () async {
      final completer = Completer<MSXProfileInfo?>();
      final code = await loadKlineShareInviteCode(
        fetchProfile: () => completer.future,
        timeout: const Duration(milliseconds: 10),
      );
      expect(code, isNull);
    });
  });

  testWidgets('海报二维码携带传入的邀请码', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => klineChartShareWidget(
            context: context,
            image: Image.memory(_pngBytes),
            inviteCode: 'ABC123',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(Uri.parse(_qrData(tester)).queryParameters['ref'], 'ABC123');
  });

  testWidgets('海报底部邀请码区上方展示通栏分割线', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => klineChartShareWidget(
            context: context,
            image: Image.memory(_pngBytes),
            inviteCode: 'ABC123',
          ),
        ),
      ),
    );
    await tester.pump();

    final divider = find.byKey(const Key('msx_kline_share_bottom_divider'));
    final bottom = find.byType(MSXSharePosterBottomWidget);
    expect(divider, findsOneWidget);
    final dividerRect = tester.getRect(divider);
    final bottomRect = tester.getRect(bottom);
    // 高 1、与底部区等宽，并紧贴在底部区上方
    expect(dividerRect.height, 1);
    expect(dividerRect.width, bottomRect.width);
    expect(dividerRect.bottom, bottomRect.top);
  });

  test('海报二维码链接：有邀请码时带 ref，无邀请码时不生成空 ref', () {
    final withCode = Uri.parse(MSXInvitationUtils.getInvitationUrl('ABC123'));
    expect(withCode.queryParameters['ref'], 'ABC123');

    final withoutCode = Uri.parse(MSXInvitationUtils.getInvitationUrl(null));
    expect(withoutCode.queryParameters.containsKey('ref'), isFalse);
  });

  testWidgets('K 线分享弹窗展示标题、海报和分享动作，且不再使用旧底部组件', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      _wrap(
        MSXKlineChartShareWidget(
          chartImage: _pngBytes,
          inviteCodeLoader: () async => 'CODE',
        ),
      ),
    );
    await tester.pump();

    expect(find.text('分享'), findsOneWidget);
    expect(find.byType(MSXShareBottomActionWidget), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Telegram'), findsOneWidget);
    expect(find.text('X'), findsOneWidget);
    expect(find.text('复制'), findsOneWidget);
    expect(find.text('下载'), findsOneWidget);
    expect(find.text('更多'), findsOneWidget);
  });

  testWidgets('邀请码未返回时弹框先展示，返回后海报刷新为带邀请码的二维码', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    final completer = Completer<String?>();
    await tester.pumpWidget(
      _wrap(
        MSXKlineChartShareWidget(
          chartImage: _pngBytes,
          inviteCodeLoader: () => completer.future,
        ),
      ),
    );
    await tester.pump();

    // 邀请码还在请求中：弹框和海报二维码已展示，不带邀请码
    expect(find.text('分享'), findsOneWidget);
    expect(_qrData(tester), isNot(contains('ref=')));

    completer.complete('ABC123');
    await tester.pump();

    expect(Uri.parse(_qrData(tester)).queryParameters['ref'], 'ABC123');
  });

  testWidgets('邀请码获取失败时弹框保持可用，海报二维码不带 ref', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      _wrap(
        MSXKlineChartShareWidget(
          chartImage: _pngBytes,
          inviteCodeLoader: () async => null,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('分享'), findsOneWidget);
    expect(_qrData(tester), isNot(contains('ref=')));
  });

  testWidgets('邀请码为空字符串时海报二维码同样不带 ref', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => klineChartShareWidget(
            context: context,
            image: Image.memory(_pngBytes),
            inviteCode: '',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(_qrData(tester), isNot(contains('ref=')));
  });
}
