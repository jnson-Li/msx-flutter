import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

void main() {
  setUp(() async {
    await Lokalise.initMock();
    // 全局错误处理会记录归因事件；隔离原生 SDK，不依赖设备或外部服务。
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.adjust.sdk/api'),
      (_) async => <String, dynamic>{},
    );
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('com.adjust.sdk/api'), null);
  });

  final translations = <Locale, String>{
    const Locale('zh', 'CN'): '当前休市中，暂不支持交易',
    const Locale('zh', 'TW'): '目前休市中，暫不支援交易',
    const Locale('en'):
        'The market is currently closed. Trading is temporarily unavailable.',
    const Locale('ja'): '現在休場中のため、取引は一時的にご利用いただけません',
    const Locale('ko'): '현재 휴장 중으로 거래를 일시적으로 이용할 수 없습니다',
  };
  // 经真实响应解包和全局 Toast 展示，覆盖错误码所在字段及全部支持语言。
  // 同时保留原有 code 优先级与未知消息回退，避免增加翻译影响其他错误。
  final envelopes = <String, Map<String, dynamic>>{
    'msg': {'code': 400, 'msg': 'RWA_006'},
    'code': {'code': 'RWA_006', 'msg': 'fixture backend message'},
    'info': {'code': 400, 'info': 'RWA_006'},
    'mc': {'rc': 1, 'mc': 'RWA_006', 'ma': <String>[]},
    'rc': {'rc': 'RWA_006', 'mc': 'fixture backend message', 'ma': <String>[]},
    'error.msg': {
      'error': {'code': 400, 'msg': 'RWA_006'},
    },
    'msgInfo.code': {
      'biz': 'future',
      'code': 400,
      'msgInfo': {'code': 'RWA_006', 'args': <String>[]},
    },
  };
  for (final translation in translations.entries) {
    for (final envelope in envelopes.entries) {
      testWidgets(
        'RWA_006 ${envelope.key} 在 ${translation.key} 显示休市提示',
        (tester) async {
          await _pumpErrorHost(tester, translation.key);
          await _expectErrorToast(tester, envelope.value, translation.value);
        },
      );
    }
  }

  testWidgets('未知错误仍显示后端原文', (tester) async {
    await _pumpErrorHost(tester, const Locale('zh', 'CN'));
    await _expectErrorToast(
        tester,
        {
          'code': 400,
          'msg': 'fixture unknown error',
        },
        'fixture unknown error');
  });

  testWidgets('保留已匹配业务错误码优先于 msg 的规则', (tester) async {
    await _pumpErrorHost(tester, const Locale('zh', 'CN'));
    await _expectErrorToast(
        tester,
        {
          'code': 'invalid_price',
          'msg': 'RWA_006',
        },
        '无效的价格');
  });
}

Future<void> _pumpErrorHost(WidgetTester tester, Locale locale) async {
  await tester.pumpWidget(MaterialApp(
    navigatorKey: Global.navigatorKey,
    locale: locale,
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    builder: (context, child) => Overlay(initialEntries: [
      OverlayEntry(builder: (_) => child!),
    ]),
    home: const Scaffold(),
  ));
  await tester.pumpAndSettle();
}

Future<void> _expectErrorToast(
  WidgetTester tester,
  Map<String, dynamic> envelope,
  String expected,
) async {
  // 使用合成响应，不发起真实交易；断言最终提示及错误已处理标记。
  // 即使断言失败也等待 Toast 消失，避免定时器残留干扰下一条测试。
  try {
    MSXDioWrapper.responseWrapper(Response<dynamic>(
      requestOptions: RequestOptions(path: '/ex/spot/order/rwa/order'),
      statusCode: 200,
      data: envelope,
    ));
  } on MSXJCBizError catch (error) {
    MSXDioWrapper.handlerJcBizError(error);
    await tester.pump();
    try {
      expect(find.text(expected), findsOneWidget);
      expect(find.text('RWA_006'), findsNothing);
      expect(MSXErrorFeedback.wasHandled(error), isTrue);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pump(const Duration(seconds: 3));
    }
    return;
  }
  fail('错误响应应产生业务异常');
}
