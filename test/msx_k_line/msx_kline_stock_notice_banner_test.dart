import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';

class _FakeStockNoticeHttpAdapter implements HttpClientAdapter {
  _FakeStockNoticeHttpAdapter(this._handler);

  final ResponseBody Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  const sampleNoticeText =
      '受美国马丁·路德·金纪念日（1月19日 周一）假期影响，麦通 MSX 平台将对【美股代币现货】及【美股代币合约】的交易时间进行调整';

  group('MSXKlineStockNoticeBanner 样式与交互测试', () {
    testWidgets('Light 模式下使用 #FFFAEB 背景与 12px 纯黑不加粗文字', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MSXKlineStockNoticeBanner(
              message: sampleNoticeText,
              isDarkOverride: false,
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find.byKey(const ValueKey('msx_kline_stock_notice_banner')),
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, const Color(0xFFFFFAEB));

      final textWidget = tester.widget<Text>(
        find.byKey(const ValueKey('msx_kline_stock_notice_text')),
      );
      expect(textWidget.data, sampleNoticeText);
      expect(textWidget.maxLines, isNull);
      expect(textWidget.overflow, isNot(TextOverflow.ellipsis));
      expect(textWidget.softWrap, isTrue);
      expect(textWidget.style?.fontSize, 12);
      expect(textWidget.style?.fontWeight, FontWeight.w400);
      expect(textWidget.style?.color, const Color(0xFF000000));
    });

    testWidgets('Dark 模式下使用 #361B06 背景与 12px 纯白不加粗文字', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MSXKlineStockNoticeBanner(
              message: sampleNoticeText,
              isDarkOverride: true,
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find.byKey(const ValueKey('msx_kline_stock_notice_banner')),
      );
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, const Color(0xFF361B06));

      final textWidget = tester.widget<Text>(
        find.byKey(const ValueKey('msx_kline_stock_notice_text')),
      );
      expect(textWidget.style?.fontSize, 12);
      expect(textWidget.style?.fontWeight, FontWeight.w400);
      expect(textWidget.style?.color, const Color(0xFFFFFFFF));
    });

    testWidgets('文案为空时不渲染横幅', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MSXKlineStockNoticeBanner(
              message: '',
              isDarkOverride: false,
            ),
          ),
        ),
      );

      expect(
        find.byKey(const ValueKey('msx_kline_stock_notice_banner')),
        findsNothing,
      );
    });

    testWidgets('点击右侧关闭按钮可隐藏休市提醒横幅', (tester) async {
      bool dismissed = false;

      // 构造带状态父组件验证点击关闭按钮后横幅从视图树移除
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Column(
                  children: [
                    if (!dismissed)
                      MSXKlineStockNoticeBanner(
                        message: sampleNoticeText,
                        isDarkOverride: false,
                        onClose: () {
                          setState(() {
                            dismissed = true;
                          });
                        },
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      expect(
        find.byKey(const ValueKey('msx_kline_stock_notice_banner')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('msx_kline_stock_notice_close_button')),
      );
      await tester.pump();

      expect(dismissed, isTrue);
      expect(
        find.byKey(const ValueKey('msx_kline_stock_notice_banner')),
        findsNothing,
      );
    });
  });

  group('MSXKlineStockNoticeRepository 接口解析测试', () {
    test('休市提醒公开接口与网关内部路径统一收敛至 resource-placement/stock-notice', () {
      expect(
        MSXKlineStockNoticeRepository.listPath,
        '/ex/app/public/resource-placement/stock-notice/list',
      );
      expect(
        MSXKlineStockNoticeRepository.internalListPath,
        '/public/resource-placement/stock-notice/list',
      );
      expect(
        MSXKlineStockNoticeRepository.detailPath(101),
        '/ex/app/public/resource-placement/stock-notice/101',
      );
      expect(
        MSXKlineStockNoticeRepository.internalDetailPath(101),
        '/public/resource-placement/stock-notice/101',
      );
    });

    test('接口返回空数组或异常时返回空字符串不展示假数据', () async {
      final emptyRepo = MSXKlineStockNoticeRepository(
        fetcher: () async => <dynamic>[],
      );
      final emptyResult = await emptyRepo.fetchActiveNoticeText(
        languageCode: 'zh-Hans',
      );
      expect(emptyResult, isEmpty);

      final errorRepo = MSXKlineStockNoticeRepository(
        fetcher: () async => throw Exception('404 not found'),
      );
      final errorResult = await errorRepo.fetchActiveNoticeText(
        languageCode: 'zh-Hans',
      );
      expect(errorResult, isEmpty);
    });

    test('接口返回有效在线多语言配置时横幅优先展示标题，完整对象同时保留标题与正文', () async {
      const nowMs = 1768800000000;
      final onlineRepo = MSXKlineStockNoticeRepository(
        fetcher: () async => [
          {
            'id': 1,
            'status': 1,
            'startTime': nowMs - 60000,
            'endTime': nowMs + 60000,
            'i18nContent':
                '{"cn":{"title":"MSX 冬令时交易时间调整通知","content":"后台下发的最新休市提醒正文"},"en":{"title":"Holiday Notice","content":"Market holiday notice"}}',
          },
        ],
      );

      final cnResult = await onlineRepo.fetchActiveNoticeText(
        languageCode: 'zh-Hans',
        nowMs: nowMs,
      );
      expect(cnResult, 'MSX 冬令时交易时间调整通知');

      final cnNotice = await onlineRepo.fetchActiveNotice(
        languageCode: 'zh-Hans',
        nowMs: nowMs,
      );
      expect(cnNotice?.displayTitle, 'MSX 冬令时交易时间调整通知');
      expect(cnNotice?.displayContent, '后台下发的最新休市提醒正文');

      final enResult = await onlineRepo.fetchActiveNoticeText(
        languageCode: 'en-US',
        nowMs: nowMs,
      );
      expect(enResult, 'Holiday Notice');
    });

    test('通过 MSXRequest.get 请求时直接消费已解包的 List 数据且不访问不存在的 .data 属性',
        () async {
      const nowMs = 1768800000000;
      Uri? requestedUri;
      final dio = Dio();
      // 模拟真实 MSXRequest.get 经由 MSXDioWrapper.responseWrapper 解包返回 List 的链路
      dio.httpClientAdapter = _FakeStockNoticeHttpAdapter((options) {
        requestedUri = options.uri;
        final payload = jsonEncode(<String, dynamic>{
          'code': 0,
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 88,
              'status': 1,
              'startTime': nowMs - 60000,
              'endTime': nowMs + 60000,
              'i18nContent': <String, dynamic>{
                'cn': <String, dynamic>{
                  'title': '休市提醒标题',
                  'content': '通过 MSXRequest 解包后的休市提醒文案',
                },
              },
            },
          ],
        });
        return ResponseBody.fromString(
          payload,
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          },
        );
      });

      final repo = MSXKlineStockNoticeRepository(
        request: MSXRequest.forTesting(dio, host: 'demo.msxzcun.click'),
      );
      final notice = await repo.fetchActiveNotice(
        languageCode: 'zh-Hans',
        nowMs: nowMs,
      );

      expect(
        requestedUri.toString(),
        'https://demo.msxzcun.click/ex/app/public/resource-placement/stock-notice/list',
      );
      expect(notice?.displayTitle, '休市提醒标题');
      expect(notice?.displayContent, '通过 MSXRequest 解包后的休市提醒文案');
    });

    test('休市提醒不再区分 RWA 与加密货币，全市场类型均支持请求与展示', () async {
      int fetchCallCount = 0;
      final repo = MSXKlineStockNoticeRepository(
        fetcher: () async {
          fetchCallCount++;
          return <Map<String, dynamic>>[
            <String, dynamic>{
              'status': 1,
              'title': sampleNoticeText,
              'content': '休市提醒完整正文内容',
            },
          ];
        },
      );

      const allTypes = <MSXKlineMarketType>[
        MSXKlineMarketType.spot,
        MSXKlineMarketType.uType,
        MSXKlineMarketType.cType,
        MSXKlineMarketType.margin,
        MSXKlineMarketType.onChainType,
        MSXKlineMarketType.stock,
        MSXKlineMarketType.rwaFutures,
      ];

      for (final marketType in allTypes) {
        expect(
          MSXKlineStockNoticeRepository.supportsMarketType(marketType),
          isTrue,
        );
        final res = await repo.fetchActiveNoticeText(
          marketType: marketType,
          languageCode: 'zh-Hans',
        );
        expect(res, sampleNoticeText);
      }
      expect(fetchCallCount, allTypes.length);
    });
  });
}
